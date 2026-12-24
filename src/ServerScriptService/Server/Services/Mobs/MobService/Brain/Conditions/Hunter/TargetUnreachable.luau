local Interest = require("../../../Combat/Interest")
local Path = require("../../../Path")

local function open(mob, evidence): boolean
	local root = mob:TargetRoot()
	if not evidence.Blind or not root then return false end

	return math.abs(root.Position.Y - mob.Root.Position.Y) <= mob.Config.path.climb.height and Path.LaneClear(mob, root.Position)
end

return function(mob)
	local target = mob:GetTarget()
	local evidence = Path.Unreachable(mob, target)
	if not target or not evidence or open(mob, evidence) then return false end

	Interest.Tick(mob, target)

	return true
end
