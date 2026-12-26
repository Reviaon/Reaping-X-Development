local Players = game:GetService("Players")

local Jloader = require("@game/ReplicatedStorage/JLoader")

local Fire = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Fire")

local Config = require("../Config")
local Weapon = require("../Weapon")
local Aim = require("../Aiming/Aim")
local Peek = require("../Aiming/Peek")
local Stance = require("../Pose/Stance")
local Nock = require("../Arrow/Nock")
local Sounds = require("./Sounds")
local Cursor = require("../Aiming/Cursor")

local Shot = {}

local shotCounter = math.random(0, 2 ^ 24)

local function victimOf(instance: Instance?): Model?
	local world = workspace:FindFirstChild("World")
	local living = world and world:FindFirstChild("Live")
	local model = instance

	while model and model.Parent ~= living do
		model = model.Parent
	end

	return if model and model:IsA("Model") then model else nil
end

local function clear(controller, root: BasePart, tip: Vector3): Vector3
	local from = root.Position + Vector3.yAxis * Config.FallbackOriginHeight + Peek.Lead(controller, root)
	local reach = tip - from
	if reach.Magnitude < Config.MinShotDistance then return tip end

	local result = workspace:Raycast(from, reach, controller.ProjectileService.Params({ Shooter = controller.Character }))

	return if result then result.Position - reach.Unit * Config.MuzzleSkin else tip
end

--@ The nocked arrow's tip as steady arms would hold it
local function tipOf(controller, state, projectile): CFrame?
	local arrow = Nock.Arrow(state, projectile)

	return if arrow then Aim.Steady(controller.Character, state, controller.ProjectileService.Tip(arrow)) else nil
end

local function muzzleOf(controller, state, projectile, root: BasePart): Vector3?
	if typeof(projectile.from) == "Vector3" then
		local shoulder = Vector3.yAxis * Config.Pitch.ShoulderHeight
		local pitched = CFrame.Angles(state.armPitch or 0, 0, 0) * (projectile.from - shoulder) + shoulder

		return root.CFrame * pitched
	end

	local tip = tipOf(controller, state, projectile)
	return if tip then tip.Position else nil
end

local function originOf(controller, state, projectile, root: BasePart): Vector3
	local muzzle = muzzleOf(controller, state, projectile, root)
	if muzzle then return clear(controller, root, muzzle) end

	return root.Position + Vector3.yAxis * Config.FallbackOriginHeight
end

function Shot.Muzzle(controller, state, projectile): (Vector3?, Vector3?)
	local root = controller.HumanoidRootPart
	if not root then return nil, nil end

	if typeof(projectile.from) == "Vector3" then
		return muzzleOf(controller, state, projectile, root), nil
	end

	local tip = tipOf(controller, state, projectile)
	if not tip then return nil, nil end

	return tip.Position, tip.XVector
end

function Shot.Build(controller, state, projectile)
	local root = controller.HumanoidRootPart
	if not root then return nil end

	local origin = originOf(controller, state, projectile, root)

	local direction = (state.aimPoint or Aim.Point(controller, projectile)) - origin

	if direction.Magnitude < Config.MinShotDistance then
		direction = root.CFrame.LookVector
	end

	return controller.ProjectileService.NewShot(origin, direction, projectile, controller.Character, nil, Stance.Name(controller, projectile))
end

function Shot.Fire(controller, state, projectile)
	local shot = Shot.Build(controller, state, projectile)
	if not shot then return end

	shotCounter += 1

	local id = shotCounter
	local relay = controller.RangedRelay
	local weaponId = Weapon.Of(controller)
	local aimed = Cursor.ShotPoint()

	shot.Id = controller.ProjectileService.ShotId(Players.LocalPlayer, id)
	state.lastShot = shot
	controller.ProjectileService.Kindle(shot, Fire.IsLit(controller.Character))

	if relay then
		relay.ReportShot:Fire(weaponId, shot.Origin, shot.Direction, shot.FiredAt, id, shot.Stance)
	end

	controller.ProjectileService.Fire(shot, {
		onHit = function(result: RaycastResult, at: number, glanced: boolean)
			local victim = victimOf(result.Instance)

			if victim and relay and not glanced then
				relay.ReportProjectileHit:Fire(id, victim, result.Position, at, result.Instance.Name)

				if weaponId then
					Cursor.Reported(weaponId, aimed)
				end
			end
		end,
	})
end

function Shot.Observe(controller, shooter, weaponId, origin, direction, firedAt, id, tier, litAt, speed, stance)
	if shooter == controller.Character then return end
	if typeof(origin) ~= "Vector3" or typeof(direction) ~= "Vector3" or typeof(firedAt) ~= "number" then return end

	local config = controller.CombatConfig
	local projectile = config and config:ResolveRanged(weaponId)
	if not projectile then return end

	local thrower = if typeof(shooter) == "Instance" then shooter else nil
	local named = if typeof(tier) == "string" then tier else nil
	local shot

	if typeof(speed) == "number" then
		shot = controller.ProjectileService.Fallen(origin, direction, speed, projectile, named)
	else
		shot = controller.ProjectileService.NewShot(origin, direction, projectile, thrower, named, if typeof(stance) == "string" then stance else nil)
		Sounds.Release(thrower, projectile)
	end

	shot.FiredAt = firedAt
	shot.Id = if typeof(id) == "string" then id else nil
	shot.LitAt = if typeof(litAt) == "number" then litAt else nil

	controller.ProjectileService.Fire(shot, {
		elapsed = math.clamp(workspace:GetServerTimeNow() - firedAt, 0, Config.MaxCatchUp),
		onPass = function(nearness: number)
			Jloader.GetHandler("CameraHandler"):Shake(Config.PassShake, nearness)
		end,
	})
end

return Shot
