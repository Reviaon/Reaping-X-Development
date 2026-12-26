local Players = game:GetService("Players")

local AmmoService = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Combat/AmmoService")
local CombatConfig = require("@game/ReplicatedStorage/Modules/Client/Controllers/Character/CombatHandler/Config")
local Fire = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Fire")
local Prompts = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Interface/Prompts")

local Config = require("./Config")

local Prompt = {}

local anchor: Attachment? = nil
local shown: ProximityPrompt? = nil

local function lightable(character: Model, weapon: string): string?
	if CombatConfig:ResolveFlame(weapon) then return Config.Prompt.Actions.Torch end

	local projectile = CombatConfig:ResolveRanged(weapon)

	return if projectile and projectile.flammable == true and AmmoService.Nocked(character) then Config.Prompt.Actions.Arrow else nil
end

local function offer(character: Model, root: BasePart): (string?, Instance?)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local weapon = character:GetAttribute("EquippedWeapon")
	if not humanoid or humanoid.Health <= 0 or typeof(weapon) ~= "string" then return nil, nil end

	if Fire.IsLit(character) then
		return Config.Prompt.Actions.Fire, (Fire.Closest(Fire.Cold(), root.Position, Fire.Config.Reach))
	end

	local action = lightable(character, weapon)

	return action, if action then (Fire.Nearest(root.Position, Fire.Config.Reach, character)) else nil
end

local function make(triggered: () -> ()): (Attachment, ProximityPrompt)
	local made = Instance.new("Attachment")
	made.Name = "LightHeld"

	local prompt = Prompts.new({
		Action = Config.Prompt.Actions.Fire,
		Reach = Fire.Config.Reach,
		Hold = Config.Prompt.Hold,
	})
	prompt.Triggered:Connect(triggered)
	prompt.Parent = made

	return made, prompt
end

local function look(triggered: () -> ())
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local action: string?, source: Instance? = nil, nil

	if character and root and root:IsA("BasePart") then
		action, source = offer(character, root)
	end

	if not source or not action then
		if anchor then
			anchor.Parent = nil
		end

		return
	end

	if not anchor or not shown then
		anchor, shown = make(triggered)
	end

	local at, prompt = anchor :: Attachment, shown :: ProximityPrompt
	prompt.ActionText = action
	at.Parent = workspace.Terrain
	at.WorldPosition = Fire.Middle(source)
end

function Prompt.Run(triggered: () -> ())
	while true do
		look(triggered)
		task.wait(Config.Prompt.Poll)
	end
end

return Prompt
