local Gaze = require("../../../Body/Gaze")
local Path = require("../../../Path")

local random = Random.new()

local ARRIVE_DISTANCE = 2
local MOVE_TIMEOUT = 7
local REFRESH = 0.25
local TRIES = 6
local WORTH = 0.6

local function pickPoint(mob): Vector3
	local radius = mob:Setting("wander_radius")
	local angle = random:NextNumber(0, math.pi * 2)
	local distance = radius * math.sqrt(random:NextNumber())

	return mob.Home + Vector3.new(math.cos(angle) * distance, 0, math.sin(angle) * distance)
end

local function openPoint(mob): Vector3
	if mob.Config.flight or not mob.Config.path then return pickPoint(mob) end

	local best, furthest = mob.Root.Position, 0

	for _ = 1, TRIES do
		local wanted = pickPoint(mob)
		local point, open = Path.Open(mob, wanted)

		if open >= mob:DistanceTo(wanted) * WORTH and open > ARRIVE_DISTANCE then return point end

		if open > furthest then
			best, furthest = point, open
		end
	end

	return best
end

local function stopIdleAction(mob, data)
	if not data.IdleAction then return end

	mob.Animation:Stop(data.IdleAction)
	data.IdleAction = nil
end

local function rest(mob, data)
	local pause = mob:Setting("wander_pause")

	data.Point = nil
	data.ResumeAt = os.clock() + random:NextNumber(pause[1], pause[2])
	mob:Stop()

	local actions = mob.Config.idle_actions

	if actions and #actions > 0 and random:NextNumber() < (mob.Config.idle_action_chance or 0) then
		data.IdleAction = actions[random:NextInteger(1, #actions)]
		mob.Animation:PlayAction(data.IdleAction)
	end
end

return {
	Travels = true,

	Enter = function(mob, data)
		rest(mob, data)
	end,

	Update = function(mob, data)
		local now = os.clock()

		if data.Point then
			if mob:DistanceTo(data.Point) <= mob:Reach(ARRIVE_DISTANCE) or now - data.MovedAt >= MOVE_TIMEOUT then
				rest(mob, data)
			elseif now >= data.SteerAt then
				data.SteerAt = now + REFRESH
				mob:MoveTo(Path.Round(mob, data.Point), "walk_speed")
			end

			return
		end

		if now < data.ResumeAt then
			Gaze.Glance(mob, data, now)
			return
		end

		stopIdleAction(mob, data)
		data.Point = openPoint(mob)
		data.MovedAt = now
		data.SteerAt = now + REFRESH
		mob:MoveTo(data.Point, "walk_speed")
	end,

	Exit = function(mob, data)
		stopIdleAction(mob, data)
		mob:Stop()
	end,
}
