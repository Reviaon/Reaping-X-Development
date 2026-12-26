--[[@
	**Ricochet**: a shot turned aside by the arena's border, the retrieval carrier's hull, or hard ground it met too flat to stick in
	- **`Follow`** follows a shot through the world (bodies aside) to whichever it meets first. If it meets neither before something solid or water, its drop lands as usual (`LandingService`)
	- **The border** (`Launch`) turns back thrown weapons only, once each: a new leg starts just inside the shell, at the same speed, aimed (leading and arcing) at the living character inside the shell nearest the thrower within `Range`; with nobody, it glances off the shell like a mirror. The leg is sent to every client as a shot with no shooter
	- **The carrier** (`Glance`) bounces any shot off its hull and is told who shot it. Every client bounces its own copy the same way (`ProjectileService.Glance`), so nothing is sent
	- **Hard ground** (`Skip`): one that grazes stone or metal skips along it (`ProjectileService.Skips`), again the same on every client
	- **A rock** (`rebounds`) bounces off everything the same way until it lies on level ground, and hurts nobody after its first bounce. Off a body it struck, `Rebound` sends it back for every client to show
	- **`Fly`** steps a shot the server owns against bodies and lands what it hits
	- **`Cancel`** calls off the legs of a shot that turns out to have hit someone before it turned
	- **Every leg is the server's:** the server steps it against bodies itself and lands hits through `RangedService:Strike`, credited to the thrower, who can't be hit by their own shot; the drop goes with the leg. A shot that already hit someone is left alone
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

local function find(shot, borders: boolean, settings: Settings): (string?, any?, number)
	local live = folder("Live")
	local params = ProjectileService.Params(shot, if live then { live } else nil)
	local lifetime = ProjectileService.Lifetime(shot)
	local t = 0

	while t < lifetime do
		local strike, struck = ProjectileService.Hull(shot, t, math.min(t + settings.Step, lifetime))
		local crossing, crossed = ProjectileService.Border(shot, t, struck)
		local result, at = ProjectileService.Cast(shot, t, crossed, params)

		if ProjectileService.Entry(shot, t, at) then return nil, nil, at end
		if result then return if ProjectileService.Skips(shot, result, at) then "Skip" else nil, result, at end
		if crossing then return if borders then "Border" else nil, crossing, crossed end
		if strike then return "Hull", strike, struck end

		t += settings.Step
	end

	return nil, nil, lifetime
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

local function aim(leg, target: Model, lead: number): Vector3
	local root = (target :: any).HumanoidRootPart :: BasePart
	return ProjectileService.Lead(leg, root.Position, root.AssemblyLinearVelocity * lead)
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
		if leg.Consumed then
			if connection then connection:Disconnect() end
			return
		end

		local now = math.min(workspace:GetServerTimeNow() - leg.FiredAt, lifetime)
		local strike, struck = ProjectileService.Hull(leg, last, now)
		local crossing, crossed = ProjectileService.Border(leg, last, struck)
		local result, at = ProjectileService.Cast(leg, last, crossed, params)

		if (crossing or strike) and not result then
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

local function launch(service, shot, drop, thrower: Model?, crossing, _: number, settings: Settings)
	if shot.Consumed or shot.Lodged then return end

	local projectile = CombatConfig:ResolveRanged(shot.Weapon)
	if not projectile then return end

	local origin = crossing.Position + crossing.Inward * settings.Inset
	local target = nearestThreat(thrower, settings.Range)
	local leg = ProjectileService.NewShot(origin, crossing.Inward, projectile, nil, shot.Tier)

	leg.Direction = if target
		then aim(leg, target, settings.Lead)
		else reflect(ProjectileService.VelocityAt(shot, workspace:GetServerTimeNow() - shot.FiredAt), crossing.Inward)
	leg.FiredAt = workspace:GetServerTimeNow()
	leg.Weapon = shot.Weapon
	leg.Id = shot.Id
	leg.Ricochet = true

	if Jloader.GlobalFunctions.DebugService.IsEnabled() then
		warn(`[Ricochet] {shot.Weapon} turns at {origin} toward {if target then target.Name else "a glance off the shell"}, heading {leg.Direction}`)
	end

	shot.Leg = leg

	service.Shot:FireAll(nil, shot.Weapon, origin, leg.Direction, leg.FiredAt, leg.Id, leg.Tier)
	Jloader.GetService("GlassService"):Shot(leg)

	Ricochet.Follow(service, leg, drop, thrower, settings)
	fly(service, leg, thrower, settings)
end

local function pass(service, shot, leg, drop, thrower: Model?, settings: Settings)
	shot.Leg = leg

	Jloader.GetService("GlassService"):Shot(leg)
	Ricochet.Follow(service, leg, drop, thrower, settings)

	if not leg.Spent then
		fly(service, leg, thrower, settings)
	end
end

local function skip(service, shot, drop, thrower: Model?, result, at: number, settings: Settings)
	if shot.Consumed or shot.Lodged then return end

	if shot.Rebounds and not shot.Skips then
		Jloader.GetService("LandingService").Struck:Fire(result.Position, false)
	end

	pass(service, shot, ProjectileService.Skip(shot, result, at), drop, thrower, settings)
end

local function glance(service, shot, drop, thrower: Model?, strike, at: number, settings: Settings)
	if shot.Consumed or shot.Lodged then return end

	if thrower then
		Jloader.GetService("RetrievalService"):Struck(strike.Id, thrower)
	end

	pass(service, shot, ProjectileService.Glance(shot, strike, at), drop, thrower, settings)
end

Ricochet.Fly = fly

local MEET = { Border = launch, Hull = glance, Skip = skip }

function Ricochet.Rebound(service, shot, thrower: Model?, position: Vector3, velocity: Vector3, settings: Settings)
	local projectile = CombatConfig:ResolveRanged(shot.Weapon)
	if not projectile then return end

	local direction, speed = ProjectileService.Recoil(velocity)
	local leg = ProjectileService.Fallen(position, direction, speed, projectile, shot.Tier)

	leg.Weapon = shot.Weapon
	leg.Id = shot.Id
	leg.Ricochet = true

	Jloader.GetService("LandingService"):Forget(shot)
	service.Shot:FireAll(nil, shot.Weapon, position, direction, leg.FiredAt, leg.Id, leg.Tier, nil, speed)
	Ricochet.Follow(service, leg, shot.Drop, thrower, settings)
end

function Ricochet.Cancel(shot)
	local leg = shot.Leg

	while leg do
		leg.Consumed = true
		Jloader.GetService("LandingService"):Forget(leg)
		leg = leg.Leg
	end
end

function Ricochet.Follow(service, shot, drop, thrower: Model?, settings: Settings)
	shot.Drop = drop

	local borders = settings.Enabled and drop ~= nil and shot.Thrown ~= nil and not shot.Ricochet
	local kind, met, at = find(shot, borders, settings)

	if kind and Jloader.GlobalFunctions.DebugService.IsEnabled() then
		warn(`[Ricochet] {shot.Weapon} meets the {kind} at {met.Position} after {at} s`)
	end

	if not kind then
		if drop then
			Jloader.GetService("LandingService"):Track(shot, drop)
		end

		return
	end

	local wait = math.max(shot.FiredAt + at - workspace:GetServerTimeNow(), 0)
	task.delay(wait, MEET[kind], service, shot, drop, thrower, met, at, settings)
end

return Ricochet
