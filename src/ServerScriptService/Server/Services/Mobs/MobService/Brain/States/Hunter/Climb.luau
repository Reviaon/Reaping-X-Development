--[[@
	**Climb**: running up the way to someone standing above it (`path.climb`), rather than fighting them from underneath
	- **The whole pack** goes, attack slots or not; the fight picks up again once they are level
	- **No way up** (`Path.Unreachable`) turns it into `Stalk`
]]
local Path = require("../../../Path")

local REFRESH = 0.2

return {
	Enter = function(mob)
		local fight = mob:Fight()

		if fight then
			fight:ReleaseSlot(mob)
		end
	end,

	Update = function(mob, data)
		local root = mob:TargetRoot()
		local now = os.clock()
		if not root or data.MovedAt and now - data.MovedAt < REFRESH then return end

		data.MovedAt = now
		mob:Unface()
		mob:MoveTo(Path.Steer(mob, root.Position, mob:GetTarget()) or root.Position, mob:Setting("chase_speed"))
	end,

	Exit = function(mob)
		mob:Stop()
		Path.Drop(mob)
	end,
}
