--[[@
	**Evacuate**: running from a disaster (`GlobalFunctions.World.Disaster`), whatever it was doing
	- **The way out** is `Disaster.Away`: to the nearer side of the sector if that is close, else ahead of it. One that can fly goes up as well
	- It gives up its target. Clear of it, it waits there, and goes home once that has been passed over (`Conditions/Shared/DisasterNear`)
]]
local Disaster = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Disaster")

local Path = require("../../../Path")

local REFRESH = 0.3
local AHEAD = 60
local CLEAR = 25

return {
	Enter = function(mob, data)
		data.MovedAt = nil
		mob.Blackboard.Returning = false
		mob.Blackboard.Retreating = false

		if mob.Team then
			mob.Team:Engage(mob, false)
		end

		if mob.Config.flight and mob.Config.startle then
			mob.Altitude = mob.Config.startle.altitude
		end

		mob:SetTarget(nil)
		mob:Calm()
		mob:Unface()
		Path.Drop(mob)
	end,

	Update = function(mob, data)
		local now = os.clock()
		local plan = Disaster.Current()
		local away = Disaster.Away(mob.Root.Position)
		if not plan or not away or (data.MovedAt and now - data.MovedAt < REFRESH) then return end

		mob.Blackboard.Evacuated = plan.Warn

		if not Disaster.Due(mob.Root.Position - away * CLEAR) then
			mob:Stop()
			return
		end

		local goal = mob.Root.Position + away * AHEAD

		data.MovedAt = now
		mob:MoveTo(Path.Steer(mob, goal) or Path.Round(mob, goal), "run_speed")
	end,

	Exit = function(mob)
		mob:Stop()
		Path.Drop(mob)
		mob.Blackboard.Returning = true
	end,
}
