local Debris = game:GetService("Debris")
local RunService = game:GetService("RunService")

local Border = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Border")
local Carrier = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Carrier")
local Lay = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Lay")
local Glass = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Glass")
local Kindle = require("@self/Kindle")
local DebugService = require("../Debug/DebugService")
local Config = require("@self/Config")
local Glance = require("@self/Glance")
local Path = require("@self/Path")
local Ray = require("@self/Ray")
local Burn = require("@self/Visual/Burn")
local Impact = require("@self/Visual/Impact")
local Motion = require("@self/Visual/Motion")
local Pool = require("@self/Visual/Pool")
local Stuck = require("@self/Visual/Stuck")
local Sink = require("@self/Visual/Sink")
local Trail = require("@self/Visual/Trail")
local Whiz = require("@self/Visual/Whiz")
local Types = require("@self/Types")
local ProjectileLibrary = require("@game/ReplicatedStorage/Libraries/ProjectileLibrary")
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

--@ How one of the weapon's `stances` changes a shot's flight, as shares of the weapon's own numbers
local function flightOf(projectile, stance: string?): { [string]: number }?
	if not stance or typeof(projectile.stances) ~= "table" then return nil end

	for _, entry in projectile.stances do
		if entry.status == stance then return entry.flight end
	end

	return nil
end

function ProjectileService.NewShot(origin: Vector3, direction: Vector3, projectile, shooter: Model?, tierName: string?, stance: string?)
	local name = tierName or ProjectileService.TierName(shooter)
	local tier = tierSettings(projectile, name)
	local flight = flightOf(projectile, stance)
	local gravity = pick(tier, projectile, "gravity", Config.Defaults.Gravity) * (flight and flight.gravity or 1)

	return {
		Origin = origin,
		Direction = direction.Unit,
		Speed = pick(tier, projectile, "speed", Config.Defaults.Speed) * (flight and flight.speed or 1),
		Gravity = Vector3.new(0, -workspace.Gravity * gravity, 0),
		MaxRange = if typeof(projectile.max_range) == "number" then projectile.max_range else Config.Defaults.Range,
		Model = projectile.model,
		Thrown = projectile.thrown,
		Tier = name,
		Stance = if flight then stance else nil,
		Depth = projectile.stick_depth,
		Radius = if typeof(projectile.hit_radius) == "number" then projectile.hit_radius else Config.Bodies.Radius,
		Impale = if typeof(projectile.impale) == "table" then projectile.impale.depth else nil,
		Look = projectile.look or projectile.thrown or projectile.model,
		Drag = pick(tier, projectile, "drag", Config.Defaults.Drag) * (flight and flight.drag or 1),
		Flammable = projectile.flammable == true,
		Rebounds = projectile.rebounds == true,
		Shooter = shooter,
		FiredAt = workspace:GetServerTimeNow(),
	}
end

--@ Which way and how fast a shot that rebounds comes back off the body it struck
function ProjectileService.Recoil(velocity: Vector3): (Vector3, number)
	local settings = Config.Rebound.Recoil
	local back = if velocity.Magnitude > 1e-3 then -velocity.Unit else Vector3.yAxis

	return (back + Vector3.yAxis * settings.Up).Unit, math.clamp(velocity.Magnitude * settings.Share, settings.Least, settings.Most)
end

--@ That shot from there on: falling, and harmless
function ProjectileService.Fallen(origin: Vector3, direction: Vector3, speed: number, projectile, tierName: string?)
	local shot: any = ProjectileService.NewShot(origin, direction, projectile, nil, tierName)

	shot.Speed = speed
	shot.MaxRange = speed * Config.Rebound.Life
	shot.Gravity *= Config.Rebound.Heavier
	shot.Skips = 1
	shot.Glances = 1
	shot.Spent = true

	return shot
end

function ProjectileService.Rests(result: RaycastResult): boolean
	return result.Normal.Y >= Config.Rebound.Floor
end

ProjectileService.Kindle = Kindle.Set
ProjectileService.Burning = Kindle.Burning
ProjectileService.PathAt = Path.At
ProjectileService.VelocityAt = Path.VelocityAt
ProjectileService.Reach = Path.Reach
ProjectileService.Sag = Path.Sag
ProjectileService.Lead = Path.Lead

function ProjectileService.Lifetime(shot): number
	return shot.MaxRange / shot.Speed
end

function ProjectileService.Params(shot, ignore: { Instance }?): RaycastParams
	local exclude: { Instance } = { visualsFolder() }

	if shot.Shooter then
		table.insert(exclude, shot.Shooter)
	end

	for _, instance in (ignore or {}) :: { Instance } do
		table.insert(exclude, instance)
	end

	if shot.Spent then
		local world = workspace:FindFirstChild("World")
		local bodies = world and world:FindFirstChild(Config.Bodies.Folder)

		if bodies then
			table.insert(exclude, bodies)
		end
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

function ProjectileService.Ray(origin: Vector3, delta: Vector3, params: RaycastParams, radius: number?): RaycastResult?
	return Ray.Cast(origin, delta, params, radius)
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

function ProjectileService.Hull(shot, from: number, to: number): (any?, number)
	if Glance.Spent(shot) then return nil, to end

	local fired = if typeof(shot.FiredAt) == "number" then shot.FiredAt else workspace:GetServerTimeNow()
	local strike = Carrier.Crossing(ProjectileService.PathAt(shot, from), ProjectileService.PathAt(shot, to), fired + to)

	if not strike then return nil, to end

	return strike, from + (to - from) * strike.Share
end

function ProjectileService.Glance(shot, strike, at: number)
	return Glance.Off(shot, strike, at, ProjectileService.VelocityAt(shot, at))
end

function ProjectileService.Skips(shot, result: RaycastResult, at: number): boolean
	return Glance.Skips(shot, result, ProjectileService.VelocityAt(shot, at))
end

function ProjectileService.Skip(shot, result: RaycastResult, at: number)
	return Glance.Skip(shot, result, at, ProjectileService.VelocityAt(shot, at))
end

function ProjectileService.Surface(a: Vector3, b: Vector3): (Vector3?, number, BasePart?)
	return Ray.Entry(a, b)
end

ProjectileService.Splash = Sink.Splash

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
	if not tip or not tip:IsA("Attachment") then return CFrame.new(part.Size.X / 2, 0, 0) end

	local half = part.Size / 2

	return tip.CFrame.Rotation + tip.CFrame.Position:Max(-half):Min(half)
end

function ProjectileService.Tip(part: BasePart): CFrame
	return part.CFrame * tipOf(part)
end

function ProjectileService.Head(part: BasePart): CFrame
	return Burn.Seat(tipOf(part))
end

function ProjectileService.Place(part: BasePart, position: Vector3, direction: Vector3): CFrame
	return orient(position, direction) * tipOf(part):Inverse()
end

function ProjectileService.Stuck(part: BasePart, position: Vector3, direction: Vector3, depthOf: number?): CFrame
	local depth = if direction.Magnitude > 0 then direction.Unit * (depthOf or Config.Stick.Depth) else Vector3.zero
	return ProjectileService.Place(part, position + depth, direction)
end

function ProjectileService.DepthOf(shot, result: RaycastResult): number
	local depth = shot.Depth or Config.Stick.Depth
	if Ray.Owner(result.Instance) then return shot.Impale or depth end

	return depth * ProjectileLibrary.Surface(result).Depth
end

ProjectileService.Template = Pool.Template

function ProjectileService.ShotId(player: Player, localId: number): string
	return `{player.UserId}:{localId}`
end

ProjectileService.Claim = Stuck.Claim
ProjectileService.Unclaim = Stuck.Unclaim

local LANDING_STEP = 1 / 20

local function landingOf(shot, params: RaycastParams): number
	local lifetime = ProjectileService.Lifetime(shot)
	local t = 0

	while t < lifetime do
		local result, at = ProjectileService.Cast(shot, t, math.min(t + LANDING_STEP, lifetime), params)
		local entry, entered = ProjectileService.Entry(shot, t, at)

		if entry then return entered end
		if result then return at end

		t += LANDING_STEP
	end

	return lifetime
end

function ProjectileService.Fire(shot, callbacks)
	callbacks = callbacks or {}

	local look = ProjectileLibrary.Look(shot.Look)
	local pool = Pool.For(shot)
	local part = pool and Pool.Take(pool)
	local body = part and Motion.Body(part, tipOf(part))
	local params = ProjectileService.Params(shot, callbacks.ignore)
	local lifetime = ProjectileService.Lifetime(shot)
	local started = os.clock() - (if typeof(callbacks.elapsed) == "number" then math.max(callbacks.elapsed, 0) else 0)
	local watch = Whiz.Watch(shot, look)
	local motion: Types.Motion? = nil
	local flame: Burn.Flame? = nil
	local last = 0
	local connection: RBXScriptConnection

	local function turn()
		if not body then return end

		local glanced = shot.Glances ~= nil
		local timed = glanced or look.Motion.Tumble > 0

		motion = Motion.Begin(look, body, glanced, if timed then landingOf(shot, params) else lifetime)
	end

	local function place(t: number)
		if part and motion then
			part.CFrame = Motion.Frame(motion, t, orient(ProjectileService.PathAt(shot, t), ProjectileService.VelocityAt(shot, t)))

			if not flame and Kindle.Burning(shot, t) then
				flame = Burn.Begin(part, tipOf(part), shot.LitAt > 0)
			end
		end
	end

	local function stop()
		connection:Disconnect()

		if part then
			Trail.End(part)
		end
	end

	local function doused()
		if flame then
			Burn.End(flame)
			flame = nil
		end
	end

	local function turned(leg, at: number)
		shot = leg

		if shot.Spent then
			params = ProjectileService.Params(shot, callbacks.ignore)
		end

		lifetime = ProjectileService.Lifetime(shot)
		started += at
		last = 0

		turn()
		place(0)
	end

	local function land(result: RaycastResult, at: number)
		stop()

		local velocity = ProjectileService.VelocityAt(shot, at)
		local owner = Ray.Owner(result.Instance)

		if flame and owner then
			Burn.Lodge(flame)
			flame = nil
		elseif flame then
			Burn.Settle(flame, result.Position)
			flame = nil
		end

		doused()

		if not owner then
			Impact.Strike(look, result, velocity)
		end

		if part and shot.Rebounds then
			if owner or not ProjectileService.Rests(result) then
				Pool.GiveBack(pool, part)
			else
				Stuck.Stick(pool, part, Lay.Frame(part.Size, Lay.Surface(result, velocity)), result, shot.Id)
			end
		elseif part and body then
			local depth = ProjectileService.DepthOf(shot, result)
			local strength = if owner then 1 else ProjectileLibrary.Surface(result).Quiver
			local frame = ProjectileService.Stuck(part, result.Position, velocity, depth)

			Stuck.Stick(pool, part, frame, result, shot.Id, Motion.Quiver(look.Quiver, strength, body, depth))
		end

		if callbacks.onHit then
			task.spawn(callbacks.onHit, result, at, shot.Glances ~= nil)
		end
	end

	if part and body then
		part.CanQuery = false
		part.CanTouch = false

		turn()
		place(0)
		Trail.Begin(part, look, body)
	end

	connection = RunService.Heartbeat:Connect(function()
		local now = math.min(os.clock() - started, lifetime)
		local strike, struck = ProjectileService.Hull(shot, last, now)
		local crossing, crossed = ProjectileService.Border(shot, last, struck)
		local result, at = ProjectileService.Cast(shot, last, crossed, params)

		if strike and not crossing and not result then
			debugSegment(ProjectileService.PathAt(shot, last), strike.Position, Config.Debug.HitColor)
			Carrier.Strike(strike)
			turned(ProjectileService.Glance(shot, strike, struck), struck)

			return
		end

		if crossing and not result then
			stop()
			debugSegment(ProjectileService.PathAt(shot, last), crossing.Position, Config.Debug.HitColor)
			Border.Pulse(crossing.Position, "Projectile")
			doused()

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
			stop()
			debugSegment(ProjectileService.PathAt(shot, last), entry.Position, Config.Debug.HitColor)

			local velocity = ProjectileService.VelocityAt(shot, entered)

			Sink.Splash(entry.Position, velocity)

			if flame then
				Burn.Hiss(entry.Position)
			end

			doused()

			if part and shot.Rebounds then
				Pool.GiveBack(pool, part)
			elseif part then
				Sink.Run(pool, part, entry.Position, velocity, params, shot.Id, ProjectileService.Place)
			end

			if callbacks.onWater then
				task.spawn(callbacks.onWater, entry, entered)
			end

			return
		end

		debugSegment(ProjectileService.PathAt(shot, last), ProjectileService.PathAt(shot, at), if result then Config.Debug.HitColor else Config.Debug.Color)

		if result and ProjectileService.Skips(shot, result, at) then
			Impact.Strike(look, result, ProjectileService.VelocityAt(shot, at))
			turned(ProjectileService.Skip(shot, result, at), at)

			return
		end

		if result then
			land(result, at)
			return
		end

		last = now
		place(now)

		if watch then
			local heard, nearness = Whiz.Step(watch, shot, now, params)

			if heard then
				watch = nil
			end

			if nearness and callbacks.onPass then
				task.spawn(callbacks.onPass, nearness)
			end
		end

		if now >= lifetime then
			stop()
			doused()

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
