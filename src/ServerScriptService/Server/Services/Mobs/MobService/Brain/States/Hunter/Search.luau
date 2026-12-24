local Gaze = require("../../../Body/Gaze")
local Path = require("../../../Path")

local random = Random.new()

local REFRESH = 0.25
local PAUSE = { 0.8, 2.2 }

local function around(center: Vector3, radius: number): Vector3
	local angle = random:NextNumber(0, math.pi * 2)
	local distance = radius * math.sqrt(random:NextNumber())

	return center + Vector3.new(math.cos(angle) * distance, 0, math.sin(angle) * distance)
end

return {
	Travels = true,

	Enter = function(mob, data)
		local search = mob.Blackboard.Search

		data.Search = search
		data.Goal = search and search.Position
		data.Arrived = false
		data.MovedAt = nil
		Path.Drop(mob)
	end,

	Update = function(mob, data)
		local search = mob.Blackboard.Search
		if not search then return end

		if search ~= data.Search then
			data.Search = search
			data.Goal = search.Position
			data.Arrived = false
			data.MovedAt = nil
			data.PauseUntil = nil
		end

		if not data.Goal then return end

		local now = os.clock()

		if data.PauseUntil and now < data.PauseUntil then
			Gaze.Glance(mob, data, now)
			return
		end

		if data.MovedAt and now - data.MovedAt < REFRESH then return end

		data.MovedAt = now

		if mob:DistanceTo(data.Goal) <= mob.Body.Radius + mob:Setting("home_radius") then
			data.Arrived = true
			data.Goal = around(search.Position, search.Radius or mob.Config.search.radius)

			if mob.Config.turning then
				data.PauseUntil = now + random:NextNumber(PAUSE[1], PAUSE[2])
				mob:Stop()
				return
			end
		end

		local quietly = data.Arrived or (search.Ease ~= nil and mob:DistanceTo(data.Goal) <= search.Ease)

		mob:MoveTo(Path.Steer(mob, data.Goal) or Path.Round(mob, data.Goal), if quietly then "walk_speed" else search.Speed or "run_speed")
	end,

	Done = function(mob)
		return mob.Blackboard.Search == nil
	end,

	Exit = function(mob)
		mob:Stop()
		Path.Drop(mob)
	end,
}
