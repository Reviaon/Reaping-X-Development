--[[@
	**StealthHandler**: how a player hidden in grass looks, on every client
	- **Who is hidden:** the server's `StealthLibrary.Stealthed` attribute on the character (crouching among grass; `StealthService/Hide`), never this client's own guess
	- **Themselves:** clothing, head, hair and gear faded to `Config.Self` (0.65); limbs under clothing gone (`Config.Covered`) from the first frame to the last, so they never show through it: going in they vanish at once as the clothing starts to fade, coming out the clothing comes back first and the limbs only once it is solid; the eye-slash icon above their root (`Icon`)
	- **Everyone else** (`Config.Others`): gone, overheads, body effects and lights included (`Config.Toggles`); the grass they move still sways, parts and rustles
	- **Stacks with the game's own fades** (`Veil`): it keeps what other code asks of each part (a hidden quiver arrow stays hidden) and puts that back when they come out
]]
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Jloader = require("@game/ReplicatedStorage/JLoader")
local StealthHandler = Jloader.CreateHandler({ Name = script.Name })

local StealthLibrary = require("@game/ReplicatedStorage/Libraries/CharacterLibrary/StealthLibrary")

local Config = require("@self/Config")
local Icon = require("@self/Icon")
local Veil = require("@self/Veil")

local limbs: { [string]: boolean } = {}

for _, name in Config.Clothing.Limbs do
	limbs[name] = true
end

local function covering(character: Model): (Instance) -> (number, boolean)
	local covered: { [Instance]: boolean } = {}
	local container = character:FindFirstChild(Config.Clothing.Container)

	if container then
		for _, piece in container:GetChildren() do
			if piece:GetAttribute(Config.Clothing.ShowLimb) then continue end

			local weld = piece:FindFirstChildWhichIsA("Weld")
			local limb = weld and weld.Part0

			if limb and limb.Parent == character and limbs[limb.Name] then
				covered[limb] = true
			end
		end
	end

	return function(instance: Instance): (number, boolean)
		local part = if instance:IsA("BasePart") then instance else instance.Parent

		if part and covered[part] then
			return Config.Covered, true
		end

		return Config.Self, false
	end
end

local function step(deltaTime: number)
	local me = Players.LocalPlayer
	local mine = false
	local myRoot: BasePart? = nil

	for _, player in Players:GetPlayers() do
		local character = player.Character
		if not character then continue end

		local hidden = character:GetAttribute(StealthLibrary.Stealthed) == true
		local own = player == me

		if hidden then
			Veil.Apply(character, if own then covering(character) else Config.Others, not own)
		else
			Veil.Release(character)
		end

		if own then
			mine = hidden

			local root = character:FindFirstChild("HumanoidRootPart")
			myRoot = if root and root:IsA("BasePart") then root else nil
		end
	end

	Veil.Step(deltaTime)
	Icon.Step(deltaTime, mine, myRoot)
end

function StealthHandler:Load()
	RunService:BindToRenderStep(script.Name, Enum.RenderPriority.Last.Value + 10, step)
end

return StealthHandler
