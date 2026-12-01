local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local PartCache = require("../World/PartCache")
local DebugService = require("../Debug/DebugService")
local Config = require("@self/Config")
local WeaponModelService = require("../Character/WeaponModelService")
local WeaponTiers = require("@game/ReplicatedStorage/Libraries/TierLibrary/WeaponTiers")

local ProjectileService = { Config = Config }

local pools = {}
local stuck: { [string]: () -> () } = {}
local claimed: { [string]: boolean } = {}

local function visualsFolder(): Instance
	local world = workspace:FindFirstChild("World")
	return world and world:FindFirstChild("Visuals") or workspace
end

local function thrownTemplate(weapon: string, tier: string?): BasePart?
	local piece = WeaponModelService.Build(weapon, tier)

	if piece and not piece:FindFirstChild(Config.Tip) then
		warn(`[ProjectileService] {weapon}'s {tier} model has no "{Config.Tip}" attachment, so it will fly sideways`)
	end

	return piece
end

local function poolFor(shot)
	local key = if shot.Thrown then `{shot.Thrown}/{shot.Tier}` else shot.Model
	if not key then return nil end
	if pools[key] then return pools[key] end

	local template = if shot.Thrown then thrownTemplate(shot.Thrown, shot.Tier) else ProjectileService.Template(shot.Model)
	if not template then return nil end

	local pool = PartCache.new(template, Config.PoolSize, visualsFolder())
	pool.ExpansionSize = Config.PoolSize
	pools[key] = pool

	return pool
end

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

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = exclude

	return params
end

function ProjectileService.MarkDodge(model: Model, seconds: number)
	local now = workspace:GetServerTimeNow()

	model:SetAttribute(Config.Dodge.From, now)
	model:SetAttribute(Config.Dodge.Until, now + seconds)
end

function ProjectileService.Dodging(model: Instance?, at: number, lead: number?): boolean
	if not model then return false end

	local from = model:GetAttribute(Config.Dodge.From)
	local untilTime = model:GetAttribute(Config.Dodge.Until)

	if typeof(from) ~= "number" or typeof(untilTime) ~= "number" then return false end

	return at >= from + (lead or 0) and at <= untilTime
end

local function dodger(instance: Instance): Model?
	local now = workspace:GetServerTimeNow()
	local current = instance.Parent

	while current and current ~= workspace do
		if current:IsA("Model") and ProjectileService.Dodging(current, now) then
			return current
		end

		current = current.Parent
	end

	return nil
end

function ProjectileService.Cast(shot, from: number, to: number, params: RaycastParams): (RaycastResult?, number)
	local a = ProjectileService.PathAt(shot, from)
	local b = ProjectileService.PathAt(shot, to)
	local result = workspace:Raycast(a, b - a, params)
	local passes = 0

	while result and passes < Config.MaxPasses do
		local through = if Config.PassThrough[result.Instance.Name] then result.Instance else dodger(result.Instance)
		if not through then break end

		params:AddToFilter(through)
		result = workspace:Raycast(a, b - a, params)
		passes += 1
	end

	if not result then return nil, to end

	local length = (b - a).Magnitude
	local share = if length > 0 then result.Distance / length else 0

	return result, from + (to - from) * share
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

function ProjectileService.Template(model: string?): BasePart?
	local folder = ReplicatedStorage.Storage.Models:FindFirstChild("Projectiles")
	local template = folder and model and folder:FindFirstChild(model)

	return if template and template:IsA("BasePart") then template else nil
end

function ProjectileService.ShotId(player: Player, localId: number): string
	return `{player.UserId}:{localId}`
end

function ProjectileService.Claim(id: string)
	local release = stuck[id]

	if release then
		release()
	else
		claimed[id] = true
	end
end

function ProjectileService.Unclaim(id: string)
	claimed[id] = nil
end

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

local function nearestBone(hit: Instance?, point: Vector3): Bone?
	if not hit or not hit:IsA("MeshPart") then return nil end

	local ok, skinned = pcall(function() return hit.HasSkinnedMesh end)
	local model = ok and skinned and hit:FindFirstAncestorWhichIsA("Model")
	if not model then return nil end

	local best, bestDistance = nil, math.huge

	for _, bone in model:GetDescendants() do
		if bone:IsA("Bone") then
			local distance = (bone.TransformedWorldCFrame.Position - point).Magnitude

			if distance < bestDistance then
				best, bestDistance = bone, distance
			end
		end
	end

	return best
end

local function giveBack(pool, part: BasePart)
	if part.Parent then
		pool:ReturnPart(part)
		return
	end

	local index = table.find(pool.InUse, part)

	if index then
		table.remove(pool.InUse, index)
	end
end

local function take(pool): BasePart
	local part = pool:GetPart()

	while not part.Parent do
		giveBack(pool, part)
		part = pool:GetPart()
	end

	return part
end

local function stick(pool, part: BasePart, result: RaycastResult, velocity: Vector3, shot)
	local id: string? = shot.Id

	if id and claimed[id] then
		claimed[id] = nil
		giveBack(pool, part)
		return
	end

	part.CFrame = ProjectileService.Stuck(part, result.Position, velocity, shot.Depth)

	local hit = result.Instance
	local bone = nearestBone(hit, result.Position)
	local weld, follow, gone
	local returned = false

	local release: () -> ()

	function release()
		if returned then return end
		returned = true

		if id and stuck[id] == release then
			stuck[id] = nil
		end

		if follow then
			follow:Disconnect()
		end

		if gone then
			gone:Disconnect()
		end

		if weld then
			weld:Destroy()
		end

		giveBack(pool, part)
	end

	if id then
		stuck[id] = release
	end

	if bone then
		local offset = bone.TransformedWorldCFrame:ToObjectSpace(part.CFrame)

		follow = RunService.PreRender:Connect(function()
			if not bone:IsDescendantOf(workspace) then
				release()
				return
			end

			part.CFrame = bone.TransformedWorldCFrame * offset
		end)
	elseif hit and not hit.Anchored then
		part.Anchored = false
		part.Massless = true

		weld = Instance.new("WeldConstraint")
		weld.Part0 = hit
		weld.Part1 = part
		weld.Parent = part

		gone = hit.AncestryChanged:Connect(function()
			if not hit:IsDescendantOf(workspace) then
				release()
			end
		end)
	end

	task.delay(Config.Stick.Time, release)
end

function ProjectileService.Fire(shot, callbacks)
	callbacks = callbacks or {}

	local pool = poolFor(shot)
	local part = pool and take(pool)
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
		local result, at = ProjectileService.Cast(shot, last, now, params)
		local reached = ProjectileService.PathAt(shot, at)

		debugSegment(ProjectileService.PathAt(shot, last), reached, if result then Config.Debug.HitColor else Config.Debug.Color)

		if result then
			connection:Disconnect()
			setTrail(trail, false)

			if part then
				stick(pool, part, result, ProjectileService.VelocityAt(shot, at), shot)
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
				giveBack(pool, part)
			end

			if callbacks.onExpire then
				task.spawn(callbacks.onExpire)
			end
		end
	end)

	return connection
end

return ProjectileService
