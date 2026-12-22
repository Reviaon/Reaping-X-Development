local Players = game:GetService("Players")

local AmmoService = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Combat/AmmoService")
local Fire = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Fire")

local Config = require("./Config")

local Prompt = {}

local anchor: Attachment? = nil

local function ready(character: Model, flammable: (string) -> boolean): boolean
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local weapon = character:GetAttribute("EquippedWeapon")

	return humanoid ~= nil
		and humanoid.Health > 0
		and typeof(weapon) == "string"
		and flammable(weapon)
		and AmmoService.Nocked(character)
		and not Fire.IsLit(character)
end

local function make(triggered: () -> ()): Attachment
	local made = Instance.new("Attachment")
	made.Name = "LightArrow"

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = Config.Prompt.Action
	prompt.ObjectText = Config.Prompt.Object
	prompt.HoldDuration = Config.Prompt.Hold
	prompt.MaxActivationDistance = Fire.Config.Reach
	prompt.RequiresLineOfSight = false
	prompt.Triggered:Connect(triggered)
	prompt.Parent = made

	return made
end

local function look(triggered: () -> (), flammable: (string) -> boolean)
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local source = if character and root and root:IsA("BasePart") and ready(character, flammable) then Fire.Nearest(root.Position, Fire.Config.Reach) else nil

	if not source then
		if anchor then
			anchor.Parent = nil
		end

		return
	end

	local at = anchor or make(triggered)
	anchor = at
	at.Parent = workspace.Terrain
	at.WorldPosition = Fire.Middle(source)
end

function Prompt.Run(triggered: () -> (), flammable: (string) -> boolean)
	while true do
		look(triggered, flammable)
		task.wait(Config.Prompt.Poll)
	end
end

return Prompt
