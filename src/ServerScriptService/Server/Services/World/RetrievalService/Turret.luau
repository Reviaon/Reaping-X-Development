local RunService = game:GetService("RunService")

local Jloader = require("@game/ReplicatedStorage/JLoader")
local Carrier = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Carrier")
local ProjectileService = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Combat/ProjectileService")

local Config = require("./Config")
local Types = require("./Types")

local Turret = {}

local fights: { [number]: Types.Fight } = {}
local rounds: { Types.Round } = {}
local fired = 0
local random = Random.new()

local function rootOf(target: Model): BasePart?
	local root = target:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

local function alive(target: Model): boolean
	local humanoid = target:FindFirstChildOfClass("Humanoid")
	return target.Parent ~= nil and humanoid ~= nil and humanoid.Health > 0
end

local function sight(shot): RaycastParams
	local world = workspace:FindFirstChild("World")
	local ignored = {}

	for _, name in Config.Turret.Ignore do
		local found = world and world:FindFirstChild(name)

		if found then
			table.insert(ignored, found)
		end
	end

	return ProjectileService.Params(shot, ignored)
end

local function pick(fight: Types.Fight, from: Vector3, now: number): Model?
	local best, newest = nil, -math.huge

	for target, angered in fight.Angered do
		local root = rootOf(target)

		if not alive(target) or not root or now - angered > Config.Turret.Memory then
			fight.Angered[target] = nil
			continue
		end

		if angered > newest and (root.Position - from).Magnitude <= Config.Turret.Range then
			best, newest = target, angered
		end
	end

	return best
end

local function engage(service, id: number, fight: Types.Fight, target: Model?, now: number)
	if fight.Target == target then return end

	fight.Target = target
	fight.Opened = now + Config.Turret.Warn
	fight.NextAt = fight.Opened
	service.Engage:FireAll(id, target)
end

local function scatter(fight: Types.Fight, now: number): Vector3
	local spread = Config.Turret.Spread
	local reach = spread.From + (spread.To - spread.From) * math.clamp((now - fight.Opened) / spread.Over, 0, 1)

	return random:NextUnitVector() * (reach * random:NextNumber() ^ 0.5)
end

local function fire(service, id: number, fight: Types.Fight, from: Vector3, target: Model, root: BasePart, now: number)
	local turret, settings = Config.Turret, Carrier.Config.Round
	local flight = (root.Position - from).Magnitude / settings.Speed
	local aimed = root.Position + root.AssemblyLinearVelocity * (flight * turret.Lead) + scatter(fight, now)

	local shot = {
		Origin = from,
		Direction = (aimed - from).Unit,
		Speed = settings.Speed,
		Gravity = Vector3.zero,
		MaxRange = settings.Reach,
		FiredAt = now,
	}

	local _, crossed = ProjectileService.Border(shot, 0, ProjectileService.Lifetime(shot))
	local result, stop = ProjectileService.Cast(shot, 0, crossed, sight(shot))
	local entry, entered = ProjectileService.Entry(shot, 0, stop)

	fired += 1

	table.insert(rounds, {
		Number = fired,
		Shot = shot,
		Target = target,
		At = 0,
		Stop = if entry then math.min(stop, entered + turret.Dive / settings.Speed) else stop,
	})

	local struck = ProjectileService.PathAt(shot, if entry then entered else stop)

	service.Round:FireAll(id, fired, struck, if result and not entry then result.Normal else nil, entry ~= nil)
	service.Shelled:Fire(struck)
	Jloader.GetService("GlassService"):Shot(shot)
end

local function closest(a: Vector3, b: Vector3, point: Vector3): Vector3
	local line = b - a
	local length = line:Dot(line)

	return if length > 0 then a + line * math.clamp((point - a):Dot(line) / length, 0, 1) else a
end

local function fly(service, round: Types.Round, now: number): boolean
	local at = math.min(now - round.Shot.FiredAt, round.Stop)
	local root = rootOf(round.Target)

	if root and alive(round.Target) and not Jloader.GlobalFunctions.StatusService:IsHitImmune(round.Target) then
		local point = closest(ProjectileService.PathAt(round.Shot, round.At), ProjectileService.PathAt(round.Shot, at), root.Position)

		if (point - root.Position).Magnitude <= Config.Turret.Girth then
			round.Shot.Consumed = true
			service.Landed:FireAll(round.Number, round.Target, point, round.Shot.Direction)
			Jloader.GetService("CombatService"):SceneStrike(round.Target, { Damage = Config.Turret.Damage })

			return true
		end
	end

	round.At = at

	return at >= round.Stop
end

local function step(service, id: number, fight: Types.Fight, now: number)
	local plan = Carrier.Plan(id)

	if not plan or now >= plan.Gone then
		fights[id] = nil
		return
	end

	local from = Carrier.Guns((Carrier.Pose(plan, now)))
	local target = pick(fight, from, now)

	engage(service, id, fight, target, now)

	if not target then
		if not next(fight.Angered) then
			fights[id] = nil
		end

		return
	end

	local root = rootOf(target)
	if not root or now < fight.NextAt then return end

	fight.NextAt = now + Config.Turret.Interval
	fire(service, id, fight, from, target, root, now)
end

function Turret.Provoke(id: number, target: Model): boolean
	if not Carrier.Plan(id) or not alive(target) then return false end

	local fight = fights[id]

	if not fight then
		fight = { Angered = {}, Target = nil, Opened = 0, NextAt = 0 }
		fights[id] = fight
	end

	fight.Angered[target] = workspace:GetServerTimeNow()

	return true
end

function Turret.Watch(service)
	RunService.Heartbeat:Connect(function()
		if not next(fights) and #rounds == 0 then return end

		local now = workspace:GetServerTimeNow()

		for id, fight in fights do
			step(service, id, fight, now)
		end

		for index = #rounds, 1, -1 do
			if fly(service, rounds[index], now) then
				table.remove(rounds, index)
			end
		end
	end)
end

return Turret
