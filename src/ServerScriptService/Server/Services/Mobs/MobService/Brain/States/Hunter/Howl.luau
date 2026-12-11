local Attacks = require("../../../Combat/Attacks")

local FALLBACK_LENGTH = 1.75

local random = Random.new()

local function finish(mob, data)
	data.Done = true
	mob.Blackboard.Howling = nil
end

return {
	Enter = function(mob, data)
		local howl = mob.Config.howl
		local blackboard = mob.Blackboard
		local now = os.clock()

		data.Howl = howl
		data.Track = mob.Animation:PlayAction(howl.animation)

		blackboard.Howling = true
		blackboard.HowledAt = now
		blackboard.HowlAt = now + random:NextNumber(howl.cooldown[1], howl.cooldown[2])

		mob:Stop()
		mob:Unface()

		Attacks.Shot(mob, howl.visual)
	end,

	Update = function(mob, data, _, elapsed)
		if data.Done then return end

		local length = if data.Track and data.Track.Length > 0 then data.Track.Length else FALLBACK_LENGTH

		if elapsed >= length then
			finish(mob, data)
		end
	end,

	Done = function(_, data)
		return data.Done == true
	end,

	Exit = function(mob, data)
		if data.Done then return end

		finish(mob, data)
		mob.Animation:Stop(data.Howl.animation)
	end,
}
