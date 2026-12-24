--[[@
	**Slope**: leans a mob's body with the ground it stands on, so it clears the hill it climbs and arrows meet it where players see it
	- **Not replicated:** each client leans it for itself, smoothly (`MobPoseHandler/Slope`), from the same reading (`World/Footing`)
	- **Read** once a think, and only after it has moved or turned; held every physics step while it isn't level
	- **Level** in the air, limp, and in a paired scene
]]
local RunService = game:GetService("RunService")

local Jloader = require("@game/ReplicatedStorage/JLoader")
local GlobalFunctions = Jloader.GlobalFunctions

local Footing = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Footing")
local Obstacles = require("../World/Obstacles")

local Slope = {}

local MOVED = 0.4
local TURNED = math.cos(math.rad(4))
local LEVEL = math.rad(0.5)

local leaning: { [any]: { Motor6D } } = {}

local function level(mob, slope)
	slope.At = nil
	if not leaning[mob] then return end

	leaning[mob] = nil
	Footing.Set(slope.Joints, CFrame.identity)
end

function Slope.Step(mob)
	local slope = mob.Slope

	if not slope then
		local stand = mob.Model:GetAttribute(Footing.Settings.Attribute)
		if typeof(stand) ~= "Vector3" then return end

		slope = { Joints = Footing.Joints(mob.Root), Stand = stand }
		mob.Slope = slope
	end

	if mob.Tier and not mob.Tier.animate or mob.Animation.Limp or mob.Arc or GlobalFunctions.PairSceneService.IsInScene(mob.Model) then
		level(mob, slope)
		return
	end

	local frame = mob.Root.CFrame
	local at = slope.At
	if at and (at.Position - frame.Position).Magnitude < MOVED and at.LookVector:Dot(frame.LookVector) > TURNED then return end

	local height = mob.Body.RootHeight
	local reading = Footing.Read(frame, height, slope.Stand, Obstacles.Params())

	if math.abs(reading.Pitch) < LEVEL and math.abs(reading.Roll) < LEVEL then
		level(mob, slope)
		slope.At = frame
		return
	end

	slope.At = frame
	slope.Lean = Footing.Lean(height, reading.Pitch, reading.Roll, reading.Lift)
	leaning[mob] = slope.Joints
end

function Slope.Drop(mob)
	leaning[mob] = nil
end

RunService.PreSimulation:Connect(function()
	for mob, joints in leaning do
		Footing.Set(joints, mob.Slope.Lean)
	end
end)

return Slope
