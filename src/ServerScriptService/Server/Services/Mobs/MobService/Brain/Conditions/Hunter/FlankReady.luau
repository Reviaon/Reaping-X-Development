local Rolls = require("../../Rolls")

return function(mob)
	local dash = mob.Config.dash
	local flank = dash and dash.flank
	if not flank then return false end

	if os.clock() < (mob.Blackboard.FlankReadyAt or 0) then return false, "cooling down" end

	local target = mob:GetTarget()
	local distance = mob:TargetDistance()

	if not target or not distance or distance > (flank.range or mob:Setting("attack_range") * 2) then return false, "out of range" end
	if not mob.Services.StatusService:IsGuardingFrom(target, mob.Root.Position) then return false, "no guard up" end

	return Rolls.Pass(mob, "flank", flank.chance, flank.retry)
end
