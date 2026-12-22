--[[@
	**OpeningHandler**: draws the opening scene (`OpeningService`) on this client
	- **Rooms:** every planned room's glass, platform and piston, placed each frame from the plan's server times
	- **Riders:** every tribute in a room is stood on its platform in the same step, just before the camera moves, so the view never shakes against the platform
	- **You:** walking input is dropped and the camera held in first person while you're in one, starting off facing the way the room does
		- The view turns back that way over the last studs before the rim, so everyone comes up facing the middle of the arena
		- At the top the camera pulls slowly back out of your eyes (`Opening/Config.Reveal`)
		- The drawn lake is hidden from you until your eyes reach the rim
]]
local RunService = game:GetService("RunService")

local Jloader = require("@game/ReplicatedStorage/JLoader")
local OpeningHandler = Jloader.CreateHandler({ Name = script.Name })

local Ride = require("@self/Ride")
local Rooms = require("@self/Rooms")

local started = false

function OpeningHandler:Load()
	if started then return end
	started = true

	Rooms.Follow()

	RunService:BindToRenderStep(script.Name, Enum.RenderPriority.Camera.Value - 2, function()
		local now = workspace:GetServerTimeNow()

		Rooms.Draw(now)
		Ride.Step(Rooms.All(), now)
	end)
end

return OpeningHandler
