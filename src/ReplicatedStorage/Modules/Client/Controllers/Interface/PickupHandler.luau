--[[@
	**PickupHandler**: turns off the prompts of pickups this player can't take, with the reason if there is one
	- It asks the same `PickupRules` as the server, which still decides when one is triggered
	- **Checked again** when a prompt streams in, the player gets a new body or dies, their tools change, or an attribute a rule watches changes
]]
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")

local Jloader = require("@game/ReplicatedStorage/JLoader")
local PickupHandler = Jloader.CreateHandler({ Name = script.Name })

local GearService = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Character/GearService")
local Prompts = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Interface/Prompts")
local PickupRules = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/PickupRules")

local TAG = PickupRules.Config.Tag

local started = false

local function check(prompt: Instance)
	if not prompt:IsA("ProximityPrompt") then return end

	local player = Players.LocalPlayer
	local allowed = PickupRules.Allowed(player, prompt)

	prompt.Enabled = allowed
	Prompts.Refuse(prompt, if allowed then nil else PickupRules.Refusal(player, prompt))
end

local function refresh()
	for _, prompt in CollectionService:GetTagged(TAG) do
		check(prompt)
	end
end

local function embodied(_: Player, character: Model)
	for _, name in PickupRules.Watched() do
		character:GetAttributeChangedSignal(name):Connect(refresh)
	end

	local humanoid = character:WaitForChild("Humanoid", GearService.Config.BodyTimeout)

	if humanoid and humanoid:IsA("Humanoid") then
		humanoid.Died:Once(refresh)
	end

	refresh()
end

function PickupHandler:Load()
	if started then return end
	started = true

	CollectionService:GetInstanceAddedSignal(TAG):Connect(check)
	GearService.Carried.Track(Players.LocalPlayer, refresh, embodied)
end

return PickupHandler
