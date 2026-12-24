--[[@
	**Stalk**: after someone it can see but has no way to (up on a platform, across a gap); `Combat/Interest` says how far along it is
	- **Seek:** it goes to as near as it can get, then round the other sides, trying each way up it can find (`Path/Scout`), looking up at them as it stops
	- **Linger:** out of ideas, it wanders about below, slower and with longer stops, watching them now and then
	- **Leave:** the target is dropped (`Actions/AcquireTarget`) and it walks off, looking back
	- **A way opening** at any point (`Path.Retest`) puts it straight back on the chase
]]
local MobTypes = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Character/MobTypes")

local Gaze = require("../../../Body/Gaze")
local Interest = require("../../../Combat/Interest")
local Path = require("../../../Path")
local Scout = require("../../../Path/Scout")

local REFRESH = 0.25
local LEG = 7
local ASIDE = math.cos(math.rad(70))
local SIDES = 4
local TRIES = 4
local WATCH = 0.45

local random = Random.new()

local function roll(range: { number }): number
	return random:NextNumber(range[1], range[2])
end

local function planar(a: Vector3, b: Vector3): number
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end

local function arrive(mob): number
	return mob:Reach(mob.Config.path.waypoint_reach + mob.Body.Radius)
end

local function halt(mob, data, seconds: number, watch: boolean)
	data.Goal = nil
	data.MovedAt = nil
	data.PauseUntil = os.clock() + seconds
	data.Watching = watch
	mob:Stop()
end

local function stand(mob, data, target: Vector3, now: number)
	if not data.Watching then
		Gaze.Glance(mob, data, now)
		return
	end

	local offset = target - mob.Root.Position
	local flat = Vector3.new(offset.X, 0, offset.Z)

	Gaze.At(mob, target)
	mob.Growling = true

	if not mob.Config.bend or flat.Magnitude > 1 and mob.Root.CFrame.LookVector:Dot(flat.Unit) < ASIDE and not mob.Config.turning then
		mob:Face(target)
	end
end

local function go(mob, data, goal: Vector3, speed: number, now: number)
	if data.Goal ~= goal then
		data.Goal = goal
		data.Since = now
		data.MovedAt = nil
	end

	mob:Unface()
	if data.MovedAt and now - data.MovedAt < REFRESH then return end

	data.MovedAt = now
	mob:MoveTo(Path.Steer(mob, goal) or Path.Round(mob, goal), speed)
end

local function seek(mob, data, target: Vector3, closest: Vector3, settings: MobTypes.Patience, now: number)
	local scout = data.Scout

	if not data.Reached then
		data.Next = closest
	elseif scout.Spot then
		data.Next = scout.Spot
	elseif not Scout.Busy(scout) then
		Scout.Next(mob, scout, target, settings.ring, data.From)
	end

	if not data.Next then return end

	if planar(mob.Root.Position, data.Next) <= arrive(mob) or data.Goal == data.Next and now - data.Since > LEG then
		data.Reached = true
		data.Next = nil
		halt(mob, data, roll(settings.pause), true)
		Scout.Next(mob, scout, target, settings.ring, data.From)
		return
	end

	go(mob, data, data.Next, mob:Setting("walk_speed") * settings.speed, now)
end

local function linger(mob, data, target: Vector3, settings: MobTypes.Patience, now: number)
	if not data.Lingering then
		data.Lingering = true
		data.Next = nil
	end

	if not data.Next then
		for _ = 1, TRIES do
			local spot = Scout.Ground(target, random:NextNumber(0, math.pi * 2), roll(settings.hang))

			if spot and math.abs(spot.Y - mob.Root.Position.Y) < settings.level then
				data.Next = spot
				break
			end
		end

		if not data.Next then
			halt(mob, data, roll(settings.rest), true)
			return
		end
	end

	if planar(mob.Root.Position, data.Next) <= arrive(mob) or data.Goal == data.Next and now - data.Since > LEG then
		data.Next = nil
		halt(mob, data, roll(settings.rest), random:NextNumber() < WATCH)
		return
	end

	go(mob, data, data.Next, mob:Setting("walk_speed"), now)
end

return {
	Travels = true,

	Enter = function(mob, data)
		local fight = mob:Fight()

		if fight then
			fight:ReleaseSlot(mob)
		end

		data.MovedAt = nil
		data.Scout = Scout.new()

		local root = mob:TargetRoot()
		local offset = if root then mob.Root.Position - root.Position else Vector3.xAxis

		data.From = math.atan2(offset.Z, offset.X) + (mob.Serial % SIDES) * math.pi * 2 / SIDES
		Path.Drop(mob)
	end,

	Update = function(mob, data)
		local target = mob:GetTarget()
		local root = mob:TargetRoot()
		local evidence = Path.Unreachable(mob, target)
		local settings = mob.Config.patience
		if not root or not evidence then return end

		Path.Retest(mob, target, root.Position)

		local now = os.clock()

		if data.PauseUntil and now < data.PauseUntil then
			stand(mob, data, root.Position, now)
			return
		end

		data.PauseUntil = nil

		if not settings then
			if planar(mob.Root.Position, evidence.Closest) <= arrive(mob) then
				halt(mob, data, 1, true)
			else
				go(mob, data, evidence.Closest, mob:Setting("walk_speed"), now)
			end
		elseif Interest.Phase(mob, target) == "seek" then
			seek(mob, data, root.Position, evidence.Closest, settings, now)
		else
			linger(mob, data, root.Position, settings, now)
		end
	end,

	Exit = function(mob)
		mob:Stop()
		mob:Unface()
		Path.Drop(mob)
	end,
}
