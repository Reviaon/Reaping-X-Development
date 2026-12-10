local MobTypes = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Character/MobTypes")
local Obstacles = require("../../../World/Obstacles")

local TRIES = 6
local ARRIVE_DISTANCE = 3
local RUN_SLACK = 1.5
local REPOSITION_TIMEOUT = 4
local REFRESH = 0.25
local BODY_ATTRIBUTE = "MobBodyHalfLength"

local random = Random.new()

local function planar(vector: Vector3): Vector3
	return Vector3.new(vector.X, 0, vector.Z)
end

local function settingsOf(mob): MobTypes.Scatter
	return mob.Config.gnaw.scatter
end

local function roll(range: { number }): number
	return random:NextNumber(range[1], range[2])
end

local function angleAround(center: Vector3, position: Vector3): number
	local offset = position - center
	return math.atan2(offset.Z, offset.X)
end

local function ringPoint(center: Vector3, angle: number, radius: number): Vector3
	return center + Vector3.new(math.cos(angle), 0, math.sin(angle)) * radius
end

local function clearance(mob, direction: Vector3, distance: number): number
	local origin = mob.Root.Position + Vector3.new(0, mob.Root.Size.Y, 0)
	local hit = workspace:Raycast(origin, direction * distance, Obstacles.Params())
	return if hit then hit.Distance else distance
end

local function runPoint(mob, body: Vector3, scatter: MobTypes.Scatter): Vector3
	local away = planar(mob.Root.Position - body)

	if away.Magnitude < 1e-3 then
		away = -planar(mob.Root.CFrame.LookVector)
	end

	away = away.Unit

	local length = roll(scatter.run)
	local margin = mob.Model:GetAttribute(BODY_ATTRIBUTE) or 0
	local best, farthest = away, -math.huge

	for _ = 1, TRIES do
		local turn = CFrame.Angles(0, math.rad(random:NextNumber(-scatter.spread, scatter.spread)), 0)
		local direction = turn:VectorToWorldSpace(away)
		local clear = clearance(mob, direction, length + margin) - margin

		if clear >= length then
			return mob.Root.Position + direction * length
		end

		if clear > farthest then
			best, farthest = direction, clear
		end
	end

	return mob.Root.Position + best * math.max(farthest, 0)
end

local function teamed(mob): boolean
	local fight = mob:Fight()
	if not fight then return false end

	for member in fight.Members do
		if member ~= mob and not member.Dead and member.Target == mob.Target then
			return true
		end
	end

	return false
end

local function startReposition(mob, data, center: Vector3)
	local scatter = settingsOf(mob)
	local fight = mob:Fight()

	data.Phase = "Reposition"
	data.Until = os.clock() + REPOSITION_TIMEOUT
	data.MovedAt = nil

	if fight and teamed(mob) then
		data.Fight = fight
		fight:SetOrbiting(mob, true)
		return
	end

	local swing = math.rad(roll(scatter.reposition_arc)) * (if random:NextNumber() < 0.5 then -1 else 1)
	data.Angle = angleAround(center, mob.Root.Position) + swing
end

local function repositionPoint(mob, data, center: Vector3): Vector3
	local angle = if data.Fight then data.Fight:OrbitAngle(mob, center, 0) else data.Angle
	return ringPoint(center, angle, mob.Config.circling.orbit_radius)
end

local function settle(mob, data, center: Vector3)
	data.Phase = "Settle"
	data.Until = os.clock() + settingsOf(mob).settle
	mob:Stop()
	mob:Face(center)
end

return {
	Enter = function(mob, data)
		mob.Blackboard.Scatter = nil

		local root = mob:TargetRoot()

		if not root then
			data.Done = true
			return
		end

		local speed = mob:Setting("run_speed")

		data.Phase = "Run"
		data.Point = runPoint(mob, root.Position, settingsOf(mob))
		data.Until = os.clock() + mob:DistanceTo(data.Point) / math.max(speed, 1) + RUN_SLACK

		mob:Unface()
		mob:MoveTo(data.Point, "run_speed")
		mob:Burst(speed)
	end,

	Update = function(mob, data)
		if data.Done then return end

		local root = mob:TargetRoot()

		if not root then
			data.Done = true
			return
		end

		local center = root.Position
		local now = os.clock()

		if data.Phase == "Run" then
			if mob:DistanceTo(data.Point) <= ARRIVE_DISTANCE or now >= data.Until then
				startReposition(mob, data, center)
			end

			return
		end

		if data.Phase == "Reposition" then
			local point = repositionPoint(mob, data, center)

			if mob:DistanceTo(point) <= ARRIVE_DISTANCE or now >= data.Until then
				settle(mob, data, center)
				return
			end

			if data.MovedAt and now - data.MovedAt < REFRESH then return end

			data.MovedAt = now
			mob:MoveTo(point, "run_speed")
			return
		end

		mob:Face(center)

		if now >= data.Until then
			data.Done = true
		end
	end,

	Locked = function(_, data)
		return not data.Done
	end,

	Done = function(_, data)
		return data.Done == true
	end,

	Exit = function(mob, data)
		if data.Fight then
			data.Fight:SetOrbiting(mob, false)
		end

		mob:Stop()
		mob:Unface()
	end,
}
