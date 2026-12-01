local Config = require("./Config")
local ProjectileService = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Combat/ProjectileService")

local Weapon = {}

function Weapon.TierSpeed(Character: Model?, projectile, key: string): number
	if not Config.TierClips[key] then return 1 end

	local tier = ProjectileService.Tier(projectile, Character)
	local speed = tier and tier.draw

	return if typeof(speed) == "number" and speed > 0 then speed else 1
end

function Weapon.Speed(Character: Model?, projectile, key: string): number
	local speeds = projectile.speeds
	local base = typeof(speeds) == "table" and speeds[key]

	return (if typeof(base) == "number" and base > 0 then base else 1) * Weapon.TierSpeed(Character, projectile, key)
end

function Weapon.Of(controller)
	local config = controller.CombatConfig
	local id = config and config:ResolveEquippedWeapon(controller)
	if not id then return nil, nil, nil end

	return id, config:ResolveRanged(id)
end

function Weapon.Keep(controller, state)
	local id, settings = Weapon.Of(controller)

	if settings then
		state.kept = { Id = id, Settings = settings }
	end
end

function Weapon.Current(controller, state)
	local id, settings = Weapon.Of(controller)

	if not id and state.kept then
		return state.kept.Id, state.kept.Settings
	end

	return id, settings
end

function Weapon.Start(projectile, key: string): number
	local starts = projectile.starts
	local start = typeof(starts) == "table" and starts[key]

	return if typeof(start) == "number" and start > 0 then start else 0
end

function Weapon.AnimationName(id: string, projectile, key: string): string
	local named = typeof(projectile.animations) == "table" and projectile.animations[key]
	return if typeof(named) == "string" then named else id .. Config.DefaultAnimations[key]
end

function Weapon.Cancelled(controller): boolean
	local Character = controller.Character
	local Humanoid = controller.Humanoid

	if not Character or not Humanoid or Humanoid.Health <= 0 then return true end
	if controller.StatusService:CheckStatuses(Character, Config.CancelOn) then return true end
	if controller.StatusService:IsHitYielded(Character) then return true end

	return controller.PairSceneService.IsInScene(Character)
end

return Weapon
