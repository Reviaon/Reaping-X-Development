--[[@
	**EnvironmentHandler**: lights the world for the arena and time of day `EnvironmentService` has set
	- **Clock:** `Lighting.ClockTime` is written every frame from `DayClock`, so the sun moves smoothly with nothing sent
	- **Presets** (`Presets`): `Storage.Lighting.<arena's Lighting>.<time of day>`, crossfaded in whenever either changes
	  - A preset is a folder of three: `Lighting` (value objects named after Lighting's properties), `InLighting` and `InCamera` (effects)
	- Zones, wind and ambience go beside `Presets` as their own modules
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Jloader = require(ReplicatedStorage:WaitForChild("JLoader"))
local EnvironmentHandler = Jloader.CreateHandler({ Name = script.Name })

local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")

local EnvironmentLibrary = require("@game/ReplicatedStorage/Libraries/EnvironmentLibrary")

local Presets = require("@self/Presets")

local DayClock = Jloader.GlobalFunctions.DayClock
local Attributes = EnvironmentLibrary.Attributes

local queued = false

local function apply()
	queued = false

	local arena = EnvironmentLibrary.Arena(workspace:GetAttribute(Attributes.Arena))
	local time = workspace:GetAttribute(Attributes.Time)
	if not arena or type(time) ~= "string" then return end

	Presets.Apply(arena.Lighting, time)
end

local function queue()
	if queued then return end

	queued = true
	task.defer(apply)
end

function EnvironmentHandler:Load()
	workspace:GetAttributeChangedSignal(Attributes.Arena):Connect(queue)
	workspace:GetAttributeChangedSignal(Attributes.Time):Connect(queue)

	RunService.RenderStepped:Connect(function()
		local hour = DayClock.Now()

		if hour then
			Lighting.ClockTime = hour
		end
	end)

	queue()
end

return EnvironmentHandler
