local MobTypes = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Character/MobTypes")
local Obstacles = require("../../../World/Obstacles")
local Path = require("../../../Path")
local Hop = require("../../../Body/Movement/Hop")

local HEAD_ON = 0.5
local HEADING_MEMORY = 2
local TRIES = 12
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

local function packHeadings(mob): { Vector3 }
	local taken = {}
	local fight = mob:Fight()
	if not fight then return taken end

	local now = os.clock()

	for member in fight.Members do
		local heading = member ~= mob and member.Blackboard.ScatterHeading

		if heading and now - (member.Blackboard.ScatterAt or 0) <= HEADING_MEMORY then
			table.insert(taken, heading)
		end
	end

	return taken
end

local function queuedAhead(mob): number
	local fight = mob:Fight()
	if not fight then return 0 end

	local now = os.clock()
	local count = 0

	for member in fight.Members do
		if member ~= mob and now - (member.Blackboard.ScatterQueuedAt or -math.huge) <= HEADING_MEMORY then
			count += 1
		end
	end

	return count
end

local function separated(direction: Vector3, taken: { Vector3 }, apart: number): boolean
	local limit = math.cos(math.rad(apart))

	for _, other in taken do
		if direction:Dot(other) > limit then return false end
	end

	return true
end

local function runPoint(mob, body: Vector3, scatter: MobTypes.Scatter): (Vector3, Vector3)
	local away = planar(mob.Root.Position - body)

	if away.Magnitude < 1e-3 then
		away = -planar(mob.Root.CFrame.LookVector)
	end

	away = away.Unit

	local length = roll(scatter.run)
	local margin = mob.Model:GetAttribute(BODY_ATTRIBUTE) or 0
	local taken = packHeadings(mob)
	local best, bestClear, bestScore = away, 0, -math.huge
	local angles = {}

	for index = 0, TRIES do
		table.insert(angles, -scatter.spread + 2 * scatter.spread * (index + random:NextNumber()) / (TRIES + 1))
	end

	random:Shuffle(angles)

	for _, angle in angles do
		local turn = CFrame.Angles(0, math.rad(angle), 0)
		local direction = turn:VectorToWorldSpace(away)
		local clear = math.clamp(clearance(mob, direction, length + margin) - margin, 0, length)
		local apart = separated(direction, taken, scatter.apart or 0)

		if clear >= length and apart then
			return mob.Root.Position + direction * length, direction
		end

		local score = clear + (if apart then length else 0)

		if score > bestScore then
			best, bestClear, bestScore = direction, clear, score
		end
	end

	return mob.Root.Position + best * bestClear, best
end

local function rollOrValue(value: number | { number } | nil): number
	if typeof(value) == "table" then return roll(value) end
	return if typeof(value) == "number" then value else 0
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
	data.Until = os.clock() + rollOrValue(settingsOf(mob).settle)
	mob:Stop()
	mob:Face(center)
end

local function hop(mob, data, center: Vector3)
	local dash = mob.Config.dash
	local speed = if dash then dash.speed else mob:Setting("run_speed")
	local now = os.clock()
	local point, heading = runPoint(mob, center, settingsOf(mob))

	data.Phase = "Run"
	data.Point = point
	data.Until = now + mob:DistanceTo(point) / math.max(speed, 1) + RUN_SLACK

	mob.Blackboard.ScatterHeading = heading
	mob.Blackboard.ScatterAt = now

	mob:Face(center)
	mob:MoveTo(point, speed)
	mob:Burst(speed)

	if dash then
		Hop.Animate(mob, dash, data, point - mob.Root.Position, now)
	end
end

return {
	Enter = function(mob, data)
		mob.Blackboard.Scatter = nil

		local root = mob:TargetRoot()

		if not root then
			data.Done = true
			return
		end

		local scatter = settingsOf(mob)
		local now = os.clock()

		data.Phase = "Wait"
		data.Until = now + queuedAhead(mob) * (scatter.stagger or 0) + rollOrValue(scatter.delay)
		mob.Blackboard.ScatterQueuedAt = now

		mob:Stop()
		mob:Face(root.Position)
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

		if data.Phase == "Wait" then
			mob:Face(center)

			if now >= data.Until then
				hop(mob, data, center)
			end

			return
		end

		if data.Phase == "Run" then
			mob:Face(center)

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

			mob:Face(center)

			if data.MovedAt and now - data.MovedAt < REFRESH then return end

			local toward = planar(center - mob.Root.Position)
			local move = planar(point - mob.Root.Position)
			local ahead = toward.Magnitude > 1e-3 and move.Magnitude > 1e-3 and toward.Unit:Dot(move.Unit) >= HEAD_ON

			data.MovedAt = now
			mob:MoveTo(Path.Round(mob, point), if ahead then "run_speed" else "walk_speed")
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
