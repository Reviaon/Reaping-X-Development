--[[@
	**Ricochet**: a thrown weapon that reaches the arena's border is turned back at the thrower's nearest threat
	- **Find** follows the throw through the world (bodies aside); it ricochets only if the border comes before anything solid
	- **Launch** runs at the moment it reaches the border. A throw that already hit someone is left alone. Otherwise a new leg starts just inside the shell, at the same speed, aimed (leading and arcing) at the living character inside the shell nearest the thrower within `Range`; with nobody, it glances off the shell like a mirror. The leg stops at the shell too
	- **The leg is the server's:** it's sent to every client as a shot with no shooter, the server steps it against bodies itself and lands hits through `RangedService:Strike`, credited to the thrower, who can't be hit by their own weapon; the weapon's drop goes with the leg (`LandingService`)
]]
local RunService = game:GetService("RunService")

local Jloader = require("@game/ReplicatedStorage/JLoader")
local CombatConfig = require("@game/ReplicatedStorage/Modules/Client/Controllers/Character/CombatHandler/Config")
local Border = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Border")
local ProjectileService = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Combat/ProjectileService")

export type Settings = {
	Enabled: boolean,
	Range: number,
	Inset: number,
	Step: number,
	Lead: number,
}

local Ricochet = {}

local function world(): Instance?
	return workspace:FindFirstChild("World")
end

local function folder(name: string): Instance?
	local root = world()
	return root and root:FindFirstChild(name)
end

local function ignoring(extra: { Instance }): { Instance }
	local list = table.clone(extra)

	for _, name in { "Live", "Visuals" } do
		local found = folder(name)

		if found then
			table.insert(list, found)
		end
	end

	return list
end

function Ricochet.Find(shot, settings: Settings): (any?, number?)
	local ignore: { Instance } = if shot.Shooter then { shot.Shooter } else {}
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignoring(ignore)
	params.RespectCanCollide = true

	local lifetime = ProjectileService.Lifetime(shot)
	local t = 0

	while t < lifetime do
		local crossing, crossed = ProjectileService.Border(shot, t, math.min(t + settings.Step, lifetime))
		local a = ProjectileService.PathAt(shot, t)

		if workspace:Raycast(a, ProjectileService.PathAt(shot, crossed) - a, params) then return nil, nil end
		if crossing then return crossing, crossed end

		t += settings.Step
	end

	return nil, nil
end

local function living(model: Instance): boolean
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	return humanoid ~= nil and humanoid.Health > 0 and model:FindFirstChild("HumanoidRootPart") ~= nil
end

local function nearestThreat(thrower: Model?, range: number): Model?
	local root = thrower and thrower:FindFirstChild("HumanoidRootPart")
	local live = folder("Live")
	if not root or not root:IsA("BasePart") or not live then return nil end

	local best, nearest = range, nil

	for _, model in live:GetChildren() do
		if model == thrower or not model:IsA("Model") or not living(model) then continue end

		local position = (model :: any).HumanoidRootPart.Position
		local gap = Border.Gap(position)
		if not gap or gap <= 0 then continue end

		local distance = (position - root.Position).Magnitude

		if distance < best then
			best, nearest = distance, model
		end
	end

	return nearest
end

local function aim(origin: Vector3, target: Model, speed: number, gravity: Vector3, lead: number): Vector3
	local root = (target :: any).HumanoidRootPart :: BasePart
	local point = root.Position
	local flight = 0

	for _ = 1, 3 do
		flight = (point - origin).Magnitude / speed
		point = root.Position + root.AssemblyLinearVelocity * flight * lead - gravity * (0.5 * flight * flight)
	end

	return (point - origin).Unit
end

local function reflect(velocity: Vector3, inward: Vector3): Vector3
	local outward = -inward
	local bounced = velocity - outward * (2 * velocity:Dot(outward))
	return if bounced.Magnitude > 1e-3 then bounced.Unit else inward
end

local function victimOf(instance: Instance): Model?
	local live = folder("Live")
	local at: Instance? = instance

	while at and at.Parent ~= live do
		at = at.Parent
	end

	return if at and at:IsA("Model") and at:FindFirstChildOfClass("Humanoid") then at else nil
end

local function fly(service, leg, thrower: Model?, settings: Settings)
	local ignore: { Instance } = {}
	local visuals = folder("Visuals")

	if visuals then table.insert(ignore, visuals) end
	if thrower then table.insert(ignore, thrower) end

	local params = ProjectileService.Params(leg, ignore)
	local lifetime = ProjectileService.Lifetime(leg)
	local last = 0
	local connection: RBXScriptConnection? = nil

	connection = RunService.Heartbeat:Connect(function()
		local now = math.min(workspace:GetServerTimeNow() - leg.FiredAt, lifetime)
		local crossing, crossed = ProjectileService.Border(leg, last, now)
		local result, at = ProjectileService.Cast(leg, last, crossed, params)

		if crossing and not result then
			if connection then connection:Disconnect() end
			return
		end

		if result then
			if connection then connection:Disconnect() end

			local victim = victimOf(result.Instance)

			if victim and thrower then
				service:Strike(leg, thrower, victim, result.Position, at, result.Instance.Name)
			end

			return
		end

		last = now

		if now >= lifetime and connection then
			connection:Disconnect()
		end
	end)
end

function Ricochet.Launch(service, shot, drop, crossing, settings: Settings)
	if shot.Consumed or shot.Lodged then return end

	local projectile = CombatConfig:ResolveRanged(shot.Weapon)
	if not projectile then return end

	local thrower: Model? = shot.Shooter
	local origin = crossing.Position + crossing.Inward * settings.Inset
	local target = nearestThreat(thrower, settings.Range)
	local leg = ProjectileService.NewShot(origin, crossing.Inward, projectile, nil, shot.Tier)

	leg.Direction = if target
		then aim(origin, target, leg.Speed, leg.Gravity, settings.Lead)
		else reflect(ProjectileService.VelocityAt(shot, workspace:GetServerTimeNow() - shot.FiredAt), crossing.Inward)
	leg.FiredAt = workspace:GetServerTimeNow()
	leg.Weapon = shot.Weapon
	leg.Id = shot.Id
	leg.Ricochet = true

	if Jloader.GlobalFunctions.DebugService.IsEnabled() then
		warn(`[Ricochet] {shot.Weapon} turns at {origin} toward {if target then target.Name else "a glance off the shell"}, heading {leg.Direction}`)
	end

	service.Shot:FireAll(nil, shot.Weapon, origin, leg.Direction, leg.FiredAt, leg.Id, leg.Tier)
	Jloader.GetService("GlassService"):Shot(leg)

	if drop then
		Jloader.GetService("LandingService"):Track(leg, drop)
	end

	fly(service, leg, thrower, settings)
end

function Ricochet.Schedule(service, shot, drop, crossing, crossedAt: number, settings: Settings)
	local wait = math.max(shot.FiredAt + crossedAt - workspace:GetServerTimeNow(), 0)
	task.delay(wait, Ricochet.Launch, service, shot, drop, crossing, settings)
end

return Ricochet
