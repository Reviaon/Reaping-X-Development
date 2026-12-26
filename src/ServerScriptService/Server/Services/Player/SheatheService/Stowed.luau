local GearService = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Character/GearService")
local WeaponModelService = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Character/WeaponModelService")
local WeaponTiers = require("@game/ReplicatedStorage/Libraries/TierLibrary/WeaponTiers")

local Config = require("./Config")
local Types = require("./Types")

local Stowed = {}

local held: { [Player]: { [string]: number } } = {}
local turn = 0

local function idOf(tool: Tool): string
	local weapon = GearService.Weapon(tool)
	return `{weapon}/{(WeaponModelService.Tier(weapon, tool:GetAttribute(WeaponTiers.Attribute)))}`
end

function Stowed.Hold(player: Player, character: Model)
	local turns = held[player] or {}
	held[player] = turns

	for _, tool in GearService.Carried.Tools(character) do
		turn += 1
		turns[idOf(tool)] = turn
	end
end

function Stowed.Forget(player: Player)
	held[player] = nil
end

function Stowed.Choose(player: Player): { [string]: Types.Sheathed }
	local turns = held[player] or {}
	local chosen: { [string]: Types.Sheathed } = {}
	local newest: { [string]: number } = {}

	for _, tool in GearService.Carried.Tools(player:FindFirstChildOfClass("Backpack")) do
		local weapon = GearService.Weapon(tool)
		local model = GearService.Find(Config.Sheathes, weapon)
		local pose = model and model:FindFirstChild(Config.Weapon)
		if not model or not pose or not pose:IsA("BasePart") then continue end

		local authored = model:GetAttribute(Config.SlotAttribute)
		local slot = if typeof(authored) == "string" then authored else weapon
		local id = idOf(tool)
		local last = turns[id] or 0

		if not newest[slot] or last > newest[slot] then
			newest[slot] = last
			chosen[slot] = { Tool = tool, Model = model, Pose = pose, Key = id }
		end
	end

	return chosen
end

return Stowed
