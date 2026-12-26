--[[@
	**Hand**: hides the weapon in this player's hand from the moment it's thrown until the server takes it
	- One off a stack leaves the rest in the hand, so there the count going down is what says it was taken (`SupplyRules`)
	- If the server hasn't by `Config.Throw.Confirm`, it refused: the weapon shows again and this client's thrown copy goes
]]
local ProjectileService = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Combat/ProjectileService")

local SupplyRules = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Character/SupplyRules")

local Config = require("../Config")

type Emptied = {
	Character: Model,
	Tool: Tool,
	Left: number,
	Parts: { BasePart },
	Shot: string?,
	At: number,
}

local Hand = {}

local function partsOf(character: Model): { BasePart }
	local parts: { BasePart } = {}

	for _, child in character:GetChildren() do
		if not child:IsA("BasePart") or not child:GetAttribute(Config.RigPart) then continue end

		table.insert(parts, child)

		for _, nested in child:GetDescendants() do
			if nested:IsA("BasePart") then
				table.insert(parts, nested)
			end
		end
	end

	return parts
end

local function fade(parts: { BasePart }, amount: number)
	for _, part in parts do
		part.LocalTransparencyModifier = amount
	end
end

function Hand.Waiting(state): boolean
	return state.emptied ~= nil
end

function Hand.Empty(character: Model, state)
	local tool = character:FindFirstChildOfClass("Tool")
	if not tool then return end

	local emptied: Emptied = {
		Character = character,
		Tool = tool,
		Left = SupplyRules.Left(tool),
		Parts = partsOf(character),
		Shot = state.lastShot and state.lastShot.Id,
		At = os.clock(),
	}

	state.emptied = emptied
	fade(emptied.Parts, 1)
end

function Hand.Update(state)
	local emptied: Emptied? = state.emptied
	if not emptied then return end

	if emptied.Tool.Parent ~= emptied.Character then
		state.emptied = nil
		return
	end

	if SupplyRules.Left(emptied.Tool) ~= emptied.Left then
		Hand.Reset(state)
		return
	end

	if os.clock() - emptied.At < Config.Throw.Confirm then
		fade(emptied.Parts, 1)
		return
	end

	Hand.Reset(state)

	if emptied.Shot then
		ProjectileService.Claim(emptied.Shot)
	end
end

function Hand.Reset(state)
	local emptied: Emptied? = state.emptied
	if not emptied then return end

	fade(emptied.Parts, 0)
	state.emptied = nil
end

return Hand
