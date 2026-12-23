local Attacks = require("../../../Combat/Attacks")
local Rolls = require("../../Rolls")

return function(mob)
	local pounce = mob.Config.pounce
	if not pounce then return false end

	if os.clock() < (mob.Blackboard.NextPounceAt or 0) then return false, "cooling down" end
	if Attacks.Spec(mob, Attacks.NextIndex(mob)).min_range then return false end

	local distance = mob:TargetDistance()
	if distance == nil or distance <= math.max(mob:Setting("attack_range"), pounce.min_range or 0) or distance > pounce.range then return false, "out of range" end

	return Rolls.Pass(mob, "pounce", pounce.chance, pounce.retry)
end
