local Debris = game:GetService("Debris")
local RunService = game:GetService("RunService")

local Border = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Border")
local Glass = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Glass")
local DebugService = require("../Debug/DebugService")
local Config = require("@self/Config")
local Ray = require("@self/Ray")
local Pool = require("@self/Visual/Pool")
local Stuck = require("@self/Visual/Stuck")
local Sink = require("@self/Visual/Sink")
local Types = require("@self/Types")
local WeaponTiers = require("@game/ReplicatedStorage/Libraries/TierLibrary/WeaponTiers")

local ProjectileService = { Config = Config }

local visualsFolder = Pool.Folder

local function debugSegment(a: Vector3, b: Vector3, color: Color3)
	if not DebugService.IsEnabled() then return end

	local length = (b - a).Magnitude
	if length < 0.01 then return end

	local part = Instance.new("Part")
	part.Name = "@ProjectileDebug"
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Material = Enum.Material.Neon
	part.Color = color
	part.Size = Vector3.new(0.08, 0.08, length)
	part.CFrame = CFrame.lookAt(a, b) * CFrame.new(0, 0, -length / 2)
	part.Parent = visualsFolder()

	Debris:AddItem(part, Config.Debug.Lifetime)
end

local function pick(tier, projectile, key: string, fallback: number): number
	local value = if typeof(tier) == "table" then tier[key] else nil

	if typeof(value) == "number" then return value end

	return if typeof(projectile[key]) == "number" then projectile[key] else fallback
end

function ProjectileService.TierName(shooter: Model?): string?
	local name = shooter and shooter:GetAttribute(WeaponTiers.EquippedAttribute)
	return if typeof(name) == "string" then name else nil
end

local function tierSettings(projectile, name: string?)
	local tiers = projectile.tiers
	return if typeof(tiers) == "table" and name ~= nil then tiers[name] else nil
end

function ProjectileService.Tier(projectile, shooter: Model?)
	return tierSettings(projectile, ProjectileService.TierName(shooter))
end

function ProjectileService.NewShot(origin: Vector3, direction: Vector3, projectile, shooter: Model?, tierName: string?)
	local name = tierName or ProjectileService.TierName(shooter)
	local tier = tierSettings(projectile, name)
	local gravity = pick(tier, projectile, "gravity", Config.Defaults.Gravity)

	return {
		Origin = origin,
		Direction = direction.Unit,
		Speed = pick(tier, projectile, "speed", Config.Defaults.Speed),
		Gravity = Vector3.new(0, -workspace.Gravity * gravity, 0),
		MaxRange = if typeof(projectile.max_range) == "number" then projectile.max_range else Config.Defaults.Range,
		Model = projectile.model,
		Thrown = projectile.thrown,
		Tier = name,
		Depth = projectile.stick_depth,
		Radius = if typeof(projectile.hit_radius) == "number" then projectile.hit_radius else Config.Bodies.Radius,
		Impale = if typeof(projectile.impale) == "table" then projectile.impale.depth else nil,
		Trail = projectile.trail,
		Shooter = shooter,
		FiredAt = workspace:GetServerTimeNow(),
	}
end

function ProjectileService.PathAt(shot, t: number): Vector3
	return shot.Origin + shot.Direction * (shot.Speed * t) + shot.Gravity * (0.5 * t * t)
end

function ProjectileService.VelocityAt(shot, t: number): Vector3
	return shot.Direction * shot.Speed + shot.Gravity * t
end

function ProjectileService.Lifetime(shot): number
	return shot.MaxRange / shot.Speed
end

function ProjectileService.Params(shot, ignore: { Instance }?): RaycastParams
	local exclude = { visualsFolder() }

	if shot.Shooter then
		table.insert(exclude, shot.Shooter)
	end

	for _, instance in ignore or {} do
		table.insert(exclude, instance)
	end

	for _, pane in Glass.Parts() do
		table.insert(exclude, pane)
	end

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = exclude
	params.RespectCanCollide = true

	return params
end

function ProjectileService.MarkDodge(model: Model, seconds: number)
	local now = workspace:GetServerTimeNow()

	model:SetAttribute(Config.Dodge.From, now)
	model:SetAttribute(Config.Dodge.Until, now + seconds)
end

ProjectileService.Dodging = Ray.Dodging

function ProjectileService.Ray(origin: Vector3, delta: Vector3, params: RaycastParams): RaycastResult?
	return Ray.Cast(origin, delta, params)
end

function ProjectileService.Cast(shot, from: number, to: number, params: RaycastParams): (RaycastResult?, number)
	local a = ProjectileService.PathAt(shot, from)
	local b = ProjectileService.PathAt(shot, to)
	local result = Ray.Cast(a, b - a, params, shot.Radius)

	if not result then return nil, to end

	local length = (b - a).Magnitude
	local share = if length > 0 then math.min((result.Position - a).Magnitude / length, 1) else 0

	return result, from + (to - from) * share
end

function ProjectileService.Border(shot, from: number, to: number): (any?, number)
	local fired = if typeof(shot.FiredAt) == "number" then shot.FiredAt else workspace:GetServerTimeNow()
	local crossing = Border.Crossing(ProjectileService.PathAt(shot, from), ProjectileService.PathAt(shot, to), fired + to)

	if not crossing then return nil, to end

	return crossing, from + (to - from) * crossing.Share
end

function ProjectileService.Surface(a: Vector3, b: Vector3): (Vector3?, number, BasePart?)
	return Ray.Entry(a, b)
end

function ProjectileService.Surfacing(point: Vector3, velocity: Vector3): (number, Vector3, Vector3)
	return Sink.Surfacing(point, velocity)
end

function ProjectileService.Entry(shot, from: number, to: number): (Types.Entry?, number)
	local a = ProjectileService.PathAt(shot, from)
	local point, share, part = Ray.Entry(a, ProjectileService.PathAt(shot, to))
	if not point then return nil, to end

	return { Position = point, Normal = Vector3.yAxis, Instance = part, Distance = (point - a).Magnitude }, from + (to - from) * share
end

local function orient(position: Vector3, velocity: Vector3): CFrame
	return CFrame.lookAt(position, position + velocity) * Config.TipRotation
end

local function tipOf(part: BasePart): CFrame
	local tip = part:FindFirstChild(Config.Tip)
	return if tip and tip:IsA("Attachment") then tip.CFrame else CFrame.new(part.Size.X / 2, 0, 0)
end

function ProjectileService.Tip(part: BasePart): CFrame
	return part.CFrame * tipOf(part)
end

function ProjectileService.Place(part: BasePart, position: Vector3, direction: Vector3): CFrame
	return orient(position, direction) * tipOf(part):Inverse()
end

function ProjectileService.Stuck(part: BasePart, position: Vector3, direction: Vector3, depthOf: number?): CFrame
	local depth = if direction.Magnitude > 0 then direction.Unit * (depthOf or Config.Stick.Depth) else Vector3.zero
	return ProjectileService.Place(part, position + depth, direction)
end

ProjectileService.Template = Pool.Template

function ProjectileService.ShotId(player: Player, localId: number): string
	return `{player.UserId}:{localId}`
end

ProjectileService.Claim = Stuck.Claim
ProjectileService.Unclaim = Stuck.Unclaim

local function trailOf(part: BasePart?, name: string?): Trail?
	local trail = part and typeof(name) == "string" and part:FindFirstChild(name, true)
	return if trail and trail:IsA("Trail") then trail else nil
end

local function setTrail(trail: Trail?, enabled: boolean)
	if not trail then return end

	if not enabled or not trail.Enabled then
		trail:Clear()
	end

	trail.Enabled = enabled
end

function ProjectileService.Fire(shot, callbacks)
	callbacks = callbacks or {}

	local pool = Pool.For(shot)
	local part = pool and Pool.Take(pool)
	local params = ProjectileService.Params(shot, callbacks.ignore)
	local lifetime = ProjectileService.Lifetime(shot)
	local started = os.clock() - (if typeof(callbacks.elapsed) == "number" then math.max(callbacks.elapsed, 0) else 0)
	local trail = trailOf(part, shot.Trail)
	local last = 0
	local connection

	if part then
		part.CanQuery = false
		part.CanTouch = false
		part.CFrame = ProjectileService.Place(part, shot.Origin, shot.Direction)
	end

	setTrail(trail, true)

	connection = RunService.Heartbeat:Connect(function()
		local now = math.min(os.clock() - started, lifetime)
		local crossing, crossed = ProjectileService.Border(shot, last, now)
		local result, at = ProjectileService.Cast(shot, last, crossed, params)

		if crossing and not result then
			connection:Disconnect()
			setTrail(trail, false)
			debugSegment(ProjectileService.PathAt(shot, last), crossing.Position, Config.Debug.HitColor)
			Border.Pulse(crossing.Position, "Projectile")

			if part then
				Pool.GiveBack(pool, part)
			end

			if callbacks.onBorder then
				task.spawn(callbacks.onBorder, crossing, crossed)
			end

			return
		end

		local entry, entered = ProjectileService.Entry(shot, last, at)

		if entry then
			connection:Disconnect()
			setTrail(trail, false)
			debugSegment(ProjectileService.PathAt(shot, last), entry.Position, Config.Debug.HitColor)

			local velocity = ProjectileService.VelocityAt(shot, entered)

			Sink.Splash(entry.Position, velocity)

			if part then
				Sink.Run(pool, part, entry.Position, velocity, params, shot.Id, ProjectileService.Place)
			end

			if callbacks.onWater then
				task.spawn(callbacks.onWater, entry, entered)
			end

			return
		end

		local reached = ProjectileService.PathAt(shot, at)

		debugSegment(ProjectileService.PathAt(shot, last), reached, if result then Config.Debug.HitColor else Config.Debug.Color)

		if result then
			connection:Disconnect()
			setTrail(trail, false)

			if part then
				local depth = if shot.Impale and Ray.Owner(result.Instance) then shot.Impale else shot.Depth
				local frame = ProjectileService.Stuck(part, result.Position, ProjectileService.VelocityAt(shot, at), depth)
				Stuck.Stick(pool, part, frame, result, shot.Id)
			end

			if callbacks.onHit then
				task.spawn(callbacks.onHit, result, at)
			end

			return
		end

		last = now

		if part then
			part.CFrame = ProjectileService.Place(part, reached, ProjectileService.VelocityAt(shot, now))
		end

		if now >= lifetime then
			connection:Disconnect()
			setTrail(trail, false)

			if part then
				Pool.GiveBack(pool, part)
			end

			if callbacks.onExpire then
				task.spawn(callbacks.onExpire)
			end
		end
	end)

	return connection
end

return ProjectileService
