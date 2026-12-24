local STEEP = 0.35
local LEVEL = 2.5
local ROUND = 2

return function(mob)
	local settings = mob.Config.path
	local root = mob:TargetRoot()
	if not settings or not root or mob.Config.flight then return false end

	local rise = root.Position.Y - mob.Root.Position.Y
	local away = mob:DistanceTo(root.Position)

	if mob.Machine.Name == "Climb" then return rise > LEVEL and away <= settings.climb.within * ROUND end
	if rise <= settings.climb.height or away > settings.climb.within then return false end

	local humanoid = root.Parent:FindFirstChildOfClass("Humanoid")

	return rise / math.max(away, 1) >= STEEP and humanoid ~= nil and humanoid.FloorMaterial ~= Enum.Material.Air
end
