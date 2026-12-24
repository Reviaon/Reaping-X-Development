local AttackInRange = require("../Shared/AttackInRange")

return function(mob)
	local root = mob:TargetRoot()
	local path = mob.Config.path
	if not root or path and root.Position.Y - mob.Root.Position.Y > path.climb.height then return false end

	return AttackInRange(mob)
end
