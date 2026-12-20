--[[@
	**SwipeHandler**: a player picking something up swipes it with their right hand, the arm turned toward it (Jae)
	- **This player** (`ProximityPromptService.PromptTriggered` on a pickup's prompt): the `Swipe` clip plays at once on their own body (it reaches everyone through their Animator), and the arm is aimed at the item
	- **Everyone else** (`PickupService.Swiped`): the server says who took what, where; each other client aims that player's arm at it, alongside the clip arriving from their Animator
	- **The aim** (`Reach`): each frame, after the clip poses it, the clip's own shoulder motion is turned by the rotation that takes its reach (`Aim`) onto the item, only around the reach; it's let go as the hand pulls in, so the pull to the chest, the hold and the return play exactly as authored at any angle; the right arm reaches at most `Across` to the left
]]
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")

local Jloader = require("@game/ReplicatedStorage/JLoader")
local SwipeHandler = Jloader.CreateHandler({ Name = script.Name })

local PickupRules = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/PickupRules")

local Config = require("@self/Config")
local Reach = require("@self/Reach")

local player = Players.LocalPlayer
local started = false

local function swipe(prompt: ProximityPrompt)
	if not prompt:HasTag(PickupRules.Config.Tag) then return end

	local character = player.Character
	local anchor = prompt.Parent
	if not character or not anchor or not anchor:IsA("Attachment") then return end

	local AnimatorService = Jloader.GlobalFunctions.AnimatorService

	if AnimatorService:HasAnimation(Config.Animation) then
		AnimatorService:PlayTrack(character, Config.Animation, {
			FadeTime = Config.Fade,
			Speed = Config.Speed,
			Priority = Config.Priority,
			Loop = false,
		})
	end

	Reach.Start(character, anchor.WorldPosition)
end

function SwipeHandler:Load()
	if started then return end
	started = true

	Reach.Run()

	ProximityPromptService.PromptTriggered:Connect(function(prompt: ProximityPrompt, by: Player)
		if by == player then
			swipe(prompt)
		end
	end)

	task.spawn(function()
		local service = Jloader.GetService("PickupService")

		if service and service.Swiped then
			service.Swiped:Connect(function(character: Model, point: Vector3)
				if typeof(character) == "Instance" and character:IsA("Model") and typeof(point) == "Vector3" and character ~= player.Character then
					Reach.Start(character, point)
				end
			end)
		end
	end)
end

return SwipeHandler
