--[[@
	**DoorPushHandler**: a player opening or shutting a door puts a hand on it, and their body behind it (Jae)
	- **Which hand:** the one on the side of the door's handle
	- **The arm** (`Arm`): the item swipe's reach (`SwipeHandler`'s clip), mirrored for the left arm. A door going away is pushed, the hand going with it until it's out of reach; a door coming toward the player is pulled, the hand drawn in across the chest
	- **The body** (`Body`): the torso winds up, then drives in behind a push or draws back with a pull, and turns toward a handle beside or behind the player. The legs stay where they are
	- **How:** the joints are posed after the clips (`Held` keeps what the clips wanted), so it needs no clip of its own and plays over any weapon idle
	- **Gives way** (`Pushes`) to attacks, rolls, recovery and pair scenes
	- **This player** starts at once, on `ProximityPromptService.PromptTriggered`; **everyone else** is shown it on `DoorService.Pushed`
]]
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")

local Jloader = require("@game/ReplicatedStorage/JLoader")
local DoorPushHandler = Jloader.CreateHandler({ Name = script.Name })

local Doors = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Doors")

local Pushes = require("@self/Pushes")

local player = Players.LocalPlayer
local started = false

function DoorPushHandler:Load()
	if started then return end
	started = true

	Pushes.Run()

	ProximityPromptService.PromptTriggered:Connect(function(prompt: ProximityPrompt, by: Player)
		local character = player.Character

		if by == player and character and prompt:HasTag(Doors.Config.Prompt) then
			Pushes.Start(character, prompt)
		end
	end)

	task.spawn(function()
		local service = Jloader.GetService("DoorService")

		if service and service.Pushed then
			service.Pushed:Connect(function(character: Model?, prompt: ProximityPrompt?)
				if character and prompt and character ~= player.Character then
					Pushes.Start(character, prompt)
				end
			end)
		end
	end)
end

return DoorPushHandler
