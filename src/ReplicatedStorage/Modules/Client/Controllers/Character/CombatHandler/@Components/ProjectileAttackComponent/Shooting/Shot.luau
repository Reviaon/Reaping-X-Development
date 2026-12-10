local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require("../Config")
local Weapon = require("../Weapon")
local Aim = require("../Aiming/Aim")
local Nock = require("../Arrow/Nock")
local Sounds = require("./Sounds")
local Cursor = require("../Aiming/Cursor")

local Shot = {}

local shotCounter = math.random(0, 2 ^ 24)
local hitEffects = nil

local function hits()
	if not hitEffects then
		local ok, module = pcall(require, ReplicatedStorage.Modules.Effects.Combat.Hit)

		if ok then
			hitEffects = module
		end
	end

	return hitEffects
end

local function surfaceColor(result: RaycastResult): Color3?
	local hit = result.Instance

	if hit == workspace.Terrain then
		local ok, color = pcall(workspace.Terrain.GetMaterialColor, workspace.Terrain, result.Material)
		return if ok then color else nil
	end

	return if hit and hit:IsA("BasePart") then hit.Color else nil
end

local function spawnObstacle(projectile, result: RaycastResult)
	Sounds.Impact(projectile, result)

	local name = projectile.obstacle_effect
	local module = typeof(name) == "string" and hits()

	if module then
		module.SpawnParticles(nil, name, result.Position, result.Normal, surfaceColor(result))
	end
end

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
	local from = root.Position + Vector3.yAxis * Config.FallbackOriginHeight
	local reach = tip - from
	if reach.Magnitude < Config.MinShotDistance then return tip end

	local result = workspace:Raycast(from, reach, controller.ProjectileService.Params({ Shooter = controller.Character }))

	return if result then result.Position - reach.Unit * Config.MuzzleSkin else tip
end

local function muzzleOf(controller, state, projectile, root: BasePart): Vector3?
	if typeof(projectile.from) == "Vector3" then
		local shoulder = Vector3.yAxis * Config.Pitch.ShoulderHeight
		local pitched = CFrame.Angles(state.armPitch or 0, 0, 0) * (projectile.from - shoulder) + shoulder

		return root.CFrame * pitched
	end

	local arrow = Nock.Arrow(state, projectile)
	return if arrow then controller.ProjectileService.Tip(arrow).Position else nil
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

	local arrow = Nock.Arrow(state, projectile)
	if not arrow then return nil, nil end

	local tip = controller.ProjectileService.Tip(arrow)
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

	return controller.ProjectileService.NewShot(origin, direction, projectile, controller.Character)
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

	if relay then
		relay.ReportShot:Fire(weaponId, shot.Origin, shot.Direction, shot.FiredAt, id)
	end

	controller.ProjectileService.Fire(shot, {
		onHit = function(result: RaycastResult, at: number)
			local victim = victimOf(result.Instance)

			if not victim then
				spawnObstacle(projectile, result)
				Cursor.Surface(aimed)
			elseif relay then
				relay.ReportProjectileHit:Fire(id, victim, result.Position, at, result.Instance.Name)

				if weaponId then
					Cursor.Reported(weaponId, aimed)
				end
			end
		end,
	})
end

function Shot.Observe(controller, shooter, weaponId, origin, direction, firedAt, id, tier)
	if shooter == controller.Character then return end
	if typeof(origin) ~= "Vector3" or typeof(direction) ~= "Vector3" or typeof(firedAt) ~= "number" then return end

	local config = controller.CombatConfig
	local projectile = config and config:ResolveRanged(weaponId)
	if not projectile then return end

	local thrower = if typeof(shooter) == "Instance" then shooter else nil
	local shot = controller.ProjectileService.NewShot(origin, direction, projectile, thrower, if typeof(tier) == "string" then tier else nil)

	Sounds.Release(thrower, projectile)

	shot.FiredAt = firedAt
	shot.Id = if typeof(id) == "string" then id else nil

	controller.ProjectileService.Fire(shot, {
		elapsed = math.clamp(workspace:GetServerTimeNow() - firedAt, 0, Config.MaxCatchUp),
		onHit = function(result: RaycastResult)
			if not victimOf(result.Instance) then
				spawnObstacle(projectile, result)
			end
		end,
	})
end

return Shot
