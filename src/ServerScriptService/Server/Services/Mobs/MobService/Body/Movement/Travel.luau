--[[@
	**Travel**: walking and running with weight (`turning`), for states marked `Travels`
	- **It turns by walking an arc.** The body goes where it points and swings round by degrees, never on the spot
	- **The turn** eases in and out (`swing`), is no tighter than `radius` studs (`tight` of that for a goal right beside it), and slows the pace (`slow`)
	- **A goal inside its circle** slows it until the circle is small enough to reach it, so it never runs rings round one
	- **Round obstacles** its head would run into (`Snout`): it bends off to the open side in time, and slows as it gets close
	- **Off** while a state faces a point (`mob:Face`), in a fight, mid-hop, and for mobs too far off to be seen
]]
local MobTypes = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Character/MobTypes")

local Snout = require("./Snout")

local Travel = {}

local AWAY = 0.5
local WRITTEN = math.rad(0.3)
local ROUND = math.rad(75)
local CLEAR = math.rad(60)
local CLOSE = 5
local LEAST = 0.3
local CRAMPED = 1.2
local CREEPING = 0.2

local function flat(vector: Vector3): Vector3
	return Vector3.new(vector.X, 0, vector.Z)
end

local function wrap(angle: number): number
	return (angle + math.pi) % (math.pi * 2) - math.pi
end

local function yawOf(look: Vector3): number
	return math.atan2(-look.X, -look.Z)
end

local function onward(mob): boolean
	local nav = mob.Navigator
	return nav ~= nil and nav.Waypoints ~= nil and nav.Index < #nav.Waypoints
end

function Travel.On(mob): MobTypes.Turning?
	local turning = mob.Config.turning
	if not turning or mob.FacePoint or mob.Nudging or mob.Halted or mob.Surging or mob.Arc then return nil end
	if mob.Tier and mob.Tier.smooth == false then return nil end

	local state = mob.Machine.State

	return if state and state.Travels then turning else nil
end

function Travel.Drop(mob)
	if not mob.Course then return end

	mob.Course = nil
	mob.WrittenHeading = nil

	if mob.Moving and not mob.Stopping and not mob.Halted and mob.Destination then
		mob.Humanoid:MoveTo(mob.Destination)
	end
end

function Travel.Off(mob): number?
	local course = mob.Course
	return course and course.Off
end

function Travel.Step(mob, turning: MobTypes.Turning, dt: number, feel: Snout.Feel?, backing: boolean): number
	local root = mob.Root
	local course = mob.Course

	if not course then
		course = { Yaw = yawOf(root.CFrame.LookVector), Rate = 0, Off = 0 }
		mob.Course = course
	end

	local off, away = 0, math.huge

	if mob.Moving and not mob.Stopping and mob.Destination then
		local offset = flat(mob.Destination - root.Position)
		away = offset.Magnitude

		if away > AWAY then
			off = wrap(yawOf(offset) - course.Yaw)
		end
	end

	course.Goal = off

	local pace = 1 - (1 - turning.slow) * math.min(math.abs(off) / (math.pi / 2), 1)

	local across = 2 * math.sin(math.min(math.abs(off), math.pi / 2))

	if away < math.huge and across > 0 and mob.DesiredSpeed > 0 then
		pace = math.min(pace, math.max(turning.most * away / across / mob.DesiredSpeed, CREEPING))
	end

	if feel and mob.Moving and not mob.Stopping and (onward(mob) or away > mob.Body.Nose + feel.Room) then
		if off * feel.Side < CLEAR then
			off += (feel.Side * ROUND - off) * (1 - math.clamp(feel.Room / feel.Span, 0, 1))
		end

		pace = math.min(pace, math.clamp(feel.Room / CLOSE, LEAST, 1))
	end

	if mob.Tight and not feel and not backing and off * mob.Tight > 0 then
		off = 0
	end

	local radius = turning.radius * math.clamp(away / (turning.radius * 2), turning.tight, 1)
	local limit = math.min(turning.most, mob.Speed / radius)
	if backing then
		limit = math.max(limit, CRAMPED)
	end

	local wanted = math.clamp(off * turning.ease, -limit, limit)
	local swing = turning.swing * dt

	course.Off = off
	course.Rate += math.clamp(wanted - course.Rate, -swing, swing)
	course.Yaw = wrap(course.Yaw + course.Rate * dt)

	local frame = CFrame.Angles(0, course.Yaw, 0)

	if mob.Facing and (not course.Written or math.abs(wrap(course.Written - course.Yaw)) > WRITTEN or not mob.Facing.Enabled) then
		course.Written = course.Yaw
		mob.Facing.CFrame = frame
		mob.Facing.Enabled = true
	end

	if mob.Moving and not backing then
		mob.Humanoid:Move(frame.LookVector)
	end

	return pace
end

return Travel
