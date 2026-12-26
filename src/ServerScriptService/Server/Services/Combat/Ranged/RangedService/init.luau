local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Jloader = require("@game/ReplicatedStorage/JLoader")
local GlobalFunctions = Jloader.GlobalFunctions

local RangedService = Jloader.CreateService({
	Name = script.Name,
	Signals = {
		Remote = { "ReportShot", "ReportProjectileHit", "AimState", "AimPitch", "AimLean", "Shot" },
		Basic = { "Fired" },
	},
})

local CombatConfig = require("@game/ReplicatedStorage/Modules/Client/Controllers/Character/CombatHandler/Config")
local Fire = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Fire")
local CorpseLibrary = require("@game/ReplicatedStorage/Libraries/CharacterLibrary/CorpseLibrary")
local Spend = require("@self/Spend")
local Pin = require("@self/Pin")
local Ricochet = require("@self/Ricochet")

RangedService.Settings = {
	OriginTolerance = 8,
	OriginLead = 0.2, --@ Seconds of the shooter's speed added to OriginTolerance, on top of their ping; the server's copy of a sliding archer trails the client's
	FireIntervalLeniency = 0.15,
	MaxClockSkew = 1,
	PathTolerance = 4,
	EarlyReportLeniency = 0.25,
	RewindWindow = 1,
	VictimTolerance = 3,
	HistoryLength = 1.2,
	LineOfSightStep = 1 / 30,
	ShotGrace = 2,
	AimStateCooldown = 1 / 20,
	AimPitchCooldown = 1 / 12,
	AimLeanCooldown = 1 / 20,
	LimbTolerance = 3,
	SeverLift = 20,
	SeveredGroup = "Default",
	SeverClearTime = 0.2,
	MaxAimPitch = 90,
	HeadLimb = "Head", --@ The limb a head shot lands on
	HeadMultiplier = 2, --@ Damage times this for a shot or throw on the head; every client's hit marker tints red for it
	Pin = { --@ An impaling throw (`throw.impale`) that carries its victim into a wall pins them there, the weapon through them
		Look = 0.6, --@ Seconds of the carry looked along for a wall
		Steep = 0.6, --@ Most upward share of a surface's normal that still counts as a wall; floors and ceilings don't pin
		Gap = 0.05, --@ Studs between the torso's back and the wall; it is stood upright facing out along the wall's normal. Touching (0.1 into it) the limbs ground against the wall and jittered about 0.1 studs a frame; with this gap they settle to about 0.01
		Hold = 1.5, --@ Seconds a living victim hangs there before falling; a dead one stays until the weapon falls or is picked up
	},
	Ricochet = { --@ A thrown weapon reaching the arena's border is turned back at the thrower's nearest threat (`Ricochet`)
		Enabled = true,
		Range = 250, --@ Studs from the thrower a threat is looked for; with nobody, it glances off the shell
		Inset = 0.5, --@ Studs inside the shell the ricochet starts
		Step = 1 / 30, --@ Seconds per step when following a shot to the border or the retrieval carrier's hull
		Lead = 1, --@ Share of the target's movement aimed ahead of
	},
}

local AIM_PHASES = { Idle = true, Drawing = true, Holding = true, Firing = true, Reloading = true }

local shots = {}
local lastShot = {}
local lastAimState = {}
local lastAimPitch = {}
local lastAimLean = {}
local history = {}

local combatService = nil

local function getCombatService()
	combatService = combatService or Jloader.GetService("CombatService")
	return combatService
end

local quiverService = nil

local function getQuiverService()
	quiverService = quiverService or Jloader.GetService("QuiverService")
	return quiverService
end

local function getLandingService()
	return Jloader.GetService("LandingService")
end

local function livingFolder()
	local world = workspace:FindFirstChild("World")
	return world and world:FindFirstChild("Live")
end

local function visualsFolder()
	local world = workspace:FindFirstChild("World")
	return world and world:FindFirstChild("Visuals")
end

local function projectileOf(character: Model, weaponId)
	if typeof(weaponId) ~= "string" then return nil end
	if character:GetAttribute("EquippedWeapon") ~= weaponId then return nil end

	return (CombatConfig:ResolveRanged(weaponId))
end

local function record()
	local living = livingFolder()
	if not living then return end

	local now = workspace:GetServerTimeNow()
	local cutoff = now - RangedService.Settings.HistoryLength

	for _, model in living:GetChildren() do
		local root = model:FindFirstChild("HumanoidRootPart")
		if not root then continue end

		local samples = history[model]

		if not samples then
			samples = {}
			history[model] = samples
		end

		table.insert(samples, { t = now, frame = root.CFrame })

		while samples[1] and samples[1].t < cutoff do
			table.remove(samples, 1)
		end
	end

	for model in history do
		if not model.Parent then
			history[model] = nil
		end
	end
end

local function boxDistance(frame: CFrame, size: Vector3, point: Vector3): number
	local relative = frame:PointToObjectSpace(point)
	local half = size / 2

	return Vector3.new(
		math.max(math.abs(relative.X) - half.X, 0),
		math.max(math.abs(relative.Y) - half.Y, 0),
		math.max(math.abs(relative.Z) - half.Z, 0)
	).Magnitude
end

local function nearestPast(victim: Model, from: number, to: number, point: Vector3): number
	local root = victim:FindFirstChild("HumanoidRootPart")
	if not root then return math.huge end

	local frame, size = victim:GetBoundingBox()
	local offset = root.CFrame:ToObjectSpace(frame)
	local best = boxDistance(frame, size, point)

	for _, sample in history[victim] or {} do
		if sample.t >= from and sample.t <= to then
			best = math.min(best, boxDistance(sample.frame * offset, size, point))
		end
	end

	return best
end

local function pathClear(shot, flightTime: number, victim: Model): boolean
	local ignore = { shot.Shooter, victim }
	local living, visuals = livingFolder(), visualsFolder()

	if living then table.insert(ignore, living) end
	if visuals then table.insert(ignore, visuals) end

	local params = GlobalFunctions.ProjectileService.Params(shot, ignore)
	local step = RangedService.Settings.LineOfSightStep
	local t = 0

	while t < flightTime do
		local nextT = math.min(t + step, flightTime)
		local result = GlobalFunctions.ProjectileService.Cast(shot, t, nextT, params)

		if result then return false end

		t = nextT
	end

	return true
end

local function prune(player: Player, now: number)
	local list = shots[player]
	if not list then return end

	for id, shot in list do
		if now - shot.FiredAt > GlobalFunctions.ProjectileService.Lifetime(shot) + RangedService.Settings.ShotGrace then
			list[id] = nil
		end
	end
end

function RangedService:HandleShot(player: Player, weaponId, origin, direction, clientTime, localId, stance)
	local settings = self.Settings
	local character = player and player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then return end

	local projectile = projectileOf(character, weaponId)
	if not projectile then return end

	if typeof(origin) ~= "Vector3" or typeof(direction) ~= "Vector3" then return end
	if typeof(clientTime) ~= "number" or typeof(localId) ~= "number" then return end
	if direction.Magnitude < 0.5 or direction.Magnitude > 1.5 then return end
	if not GlobalFunctions.StatusService:IsAlive(character) then return end
	if GlobalFunctions.StatusService:IsHitYielded(character) then return end
	local trail = root.AssemblyLinearVelocity.Magnitude * (player:GetNetworkPing() + settings.OriginLead)
	if (origin - root.Position).Magnitude > settings.OriginTolerance + trail then return end

	local now = workspace:GetServerTimeNow()
	local tier = GlobalFunctions.ProjectileService.Tier(projectile, character)
	local speed = tier and tier.draw
	local interval = (if typeof(projectile.fire_interval) == "number" then projectile.fire_interval else 0)
		/ (if typeof(speed) == "number" and speed > 0 then speed else 1)

	if lastShot[player] and now - lastShot[player] < interval - settings.FireIntervalLeniency then return end

	prune(player, now)

	shots[player] = shots[player] or {}
	if shots[player][localId] then return end

	local shot = GlobalFunctions.ProjectileService.NewShot(origin, direction, projectile, character, nil, if typeof(stance) == "string" then stance else nil)

	local spent, drop = Spend.Take(player, character, projectile)
	if not spent then return end

	shot.FiredAt = math.clamp(clientTime, now - settings.MaxClockSkew, now)
	shot.Weapon = weaponId
	shot.Id = if drop then GlobalFunctions.ProjectileService.ShotId(player, localId) else nil

	GlobalFunctions.ProjectileService.Kindle(shot, Jloader.GetService("FireService"):Loosed(character))

	shots[player][localId] = shot
	lastShot[player] = now

	self.Shot:FireExcept(player, character, weaponId, origin, shot.Direction, shot.FiredAt, shot.Id, shot.Tier, shot.LitAt, nil, shot.Stance)
	self.Fired:Fire(character, origin, shot.Direction)
	Jloader.GetService("GlassService"):Shot(shot)
	Jloader.GetService("FireService"):Shot(shot)

	Ricochet.Follow(self, shot, drop, character, settings.Ricochet)
end

function RangedService:Loose(archer: Model, origin: Vector3, direction: Vector3, harmless: boolean?)
	local weaponId = archer:GetAttribute("EquippedWeapon")
	local projectile = projectileOf(archer, weaponId)
	if not projectile then return nil end

	local shot = GlobalFunctions.ProjectileService.NewShot(origin, direction, projectile, archer)
	shot.Weapon = weaponId
	GlobalFunctions.ProjectileService.Kindle(shot, Fire.IsLit(archer))

	self.Shot:FireAll(archer, weaponId, origin, shot.Direction, shot.FiredAt, nil, shot.Tier, shot.LitAt)
	Jloader.GetService("GlassService"):Shot(shot)
	Jloader.GetService("FireService"):Shot(shot)

	if not harmless then
		Ricochet.Follow(self, shot, nil, archer, self.Settings.Ricochet)
		Ricochet.Fly(self, shot, archer, self.Settings.Ricochet)
	end

	return shot
end

local function limbOf(victim: Model, limbName, hitPosition: Vector3): BasePart?
	if typeof(limbName) ~= "string" then return nil end

	local known = false

	for _, partName in CorpseLibrary.Limbs do
		if partName == limbName then
			known = true
			break
		end
	end

	local limb = known and victim:FindFirstChild(limbName)
	if not limb or not limb:IsA("BasePart") or limb:GetAttribute(CorpseLibrary.TakenAttribute) then return nil end

	local reach = limb.Size.Magnitude / 2 + RangedService.Settings.LimbTolerance

	return if (limb.Position - hitPosition).Magnitude <= reach then limb else nil
end

local function corpseFolder(): Instance
	local found = workspace

	for _, segment in CorpseLibrary.FolderPath do
		local child = found:FindFirstChild(segment)

		if not child then
			child = Instance.new("Folder")
			child.Name = segment
			child.Parent = found
		end

		found = child
	end

	return found
end

local function holderFor(victim: Model, limb: BasePart): Model
	local holder = Instance.new("Model")
	holder.Name = victim.Name .. " " .. limb.Name

	local humanoid = Instance.new("Humanoid")
	humanoid.EvaluateStateMachine = false
	humanoid.RequiresNeck = false
	humanoid.BreakJointsOnDeath = false
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	humanoid.Parent = holder

	for _, child in victim:GetChildren() do
		if child:IsA("Clothing") or child:IsA("BodyColors") then
			child:Clone().Parent = holder
		end
	end

	return holder
end

function RangedService:CarryLimb(victim: Model, limb: BasePart, velocity: Vector3, carry: number)
	GlobalFunctions.RagdollService.Sever(victim, limb)

	for _, part in victim:GetDescendants() do
		if part ~= limb and part:IsA("BasePart") then
			local ignore = Instance.new("NoCollisionConstraint")
			ignore.Part0 = limb
			ignore.Part1 = part
			ignore.Parent = limb
		end
	end

	local holder = holderFor(victim, limb)

	limb:SetAttribute(CorpseLibrary.TakenAttribute, true)
	limb.Parent = holder
	holder.PrimaryPart = limb
	holder.Parent = corpseFolder()

	limb.Anchored = false
	limb.CanCollide = false
	limb.CollisionGroup = self.Settings.SeveredGroup

	if limb:CanSetNetworkOwnership() then
		limb:SetNetworkOwner(nil)
	end

	local carried = velocity * carry
	limb.AssemblyLinearVelocity = Vector3.new(carried.X, math.max(carried.Y, 0) + self.Settings.SeverLift, carried.Z)
	Debris:AddItem(holder, CorpseLibrary.Lifetime)

	task.delay(self.Settings.SeverClearTime, function()
		if limb.Parent then
			limb.CanCollide = true
		end
	end)
end

local function refuse(reason: string)
	if GlobalFunctions.DebugService.IsEnabled() then
		warn(`[Ranged] Hit refused: {reason}`)
	end
end

function RangedService:HandleHit(player: Player, localId, victim, hitPosition, flightTime, limbName)
	local settings = self.Settings
	local character = player and player.Character
	if not character then return end

	local shot = shots[player] and shots[player][localId]
	if not shot or shot.Consumed or shot.Shooter ~= character then return refuse("unknown or spent shot") end

	if typeof(victim) ~= "Instance" or not victim:IsA("Model") or victim == character then return end
	if typeof(hitPosition) ~= "Vector3" or typeof(flightTime) ~= "number" then return end

	local living = livingFolder()
	if not living or victim.Parent ~= living then return refuse(`{victim.Name} is not under World.Live`) end
	if not victim:FindFirstChildOfClass("Humanoid") then return refuse(`{victim.Name} has no Humanoid`) end

	local lifetime = GlobalFunctions.ProjectileService.Lifetime(shot)
	if flightTime < 0 or flightTime > lifetime then return refuse("flight time out of range") end

	local now = workspace:GetServerTimeNow()
	local landed = shot.FiredAt + flightTime

	if now < landed - settings.EarlyReportLeniency then return refuse("reported before the arrow could land") end
	if now - landed > settings.RewindWindow + settings.ShotGrace then return refuse("report too late") end
	if GlobalFunctions.ProjectileService.Dodging(victim, landed, player:GetNetworkPing() / 2) then return refuse(`{victim.Name} sidestepped the shot`) end

	local offPath = (GlobalFunctions.ProjectileService.PathAt(shot, flightTime) - hitPosition).Magnitude
	if offPath > settings.PathTolerance then return refuse(string.format("%.1f studs off the path", offPath)) end

	local offBody = nearestPast(victim, landed - settings.RewindWindow, landed + settings.EarlyReportLeniency, hitPosition)
	if offBody > settings.VictimTolerance then return refuse(string.format("%.1f studs from %s", offBody, victim.Name)) end
	if not pathClear(shot, flightTime, victim) then return refuse("path blocked by the world") end
	if GlobalFunctions.ProjectileService.Border(shot, 0, flightTime) then return refuse("path crosses the arena's border") end

	if self:Strike(shot, character, victim, hitPosition, flightTime, limbName) then return end

	return refuse(`CombatService refused the hit on {victim.Name} (no profile, immune, guarding or dodging)`)
end

function RangedService:Strike(shot, character: Model, victim: Model, hitPosition: Vector3, flightTime: number, limbName: unknown): boolean
	local settings = self.Settings
	local profile = GlobalFunctions.ServerController:GetProfile(victim)
	if not profile then return false end

	shot.Consumed = true

	local velocity = GlobalFunctions.ProjectileService.VelocityAt(shot, flightTime)
	local humanoid = victim:FindFirstChildOfClass("Humanoid")
	local alive = humanoid.Health > 0
	local limb = limbOf(victim, limbName, hitPosition)
	local head = limb ~= nil and limb.Name == settings.HeadLimb

	local projectile = CombatConfig:ResolveRanged(shot.Weapon)

	local accepted = getCombatService():LandHit(character, victim, profile, shot.Weapon, 1, nil, {
		Point = hitPosition,
		Normal = if velocity.Magnitude > 0 then -velocity.Unit else Vector3.yAxis,
		Head = head,
		Ranged = true,
		Origin = shot.Origin,
	}, projectile and projectile.unblockable == true, {
		Tier = shot.Tier,
		Damage = projectile and projectile.damage,
		Multiplier = if head then settings.HeadMultiplier else nil,
	})

	if not accepted then return false end

	Ricochet.Cancel(shot)

	if GlobalFunctions.ProjectileService.Burning(shot, flightTime) then
		Jloader.GetService("FireService"):Ignite(victim, if limb then limb.Name else hitPosition, nil, character)
	end

	if shot.Rebounds then
		Ricochet.Rebound(self, shot, character, hitPosition, velocity, settings.Ricochet)
	elseif shot.Id then
		getLandingService():Lodge(shot, victim)
	end

	local impale = projectile and projectile.impale

	if typeof(impale) == "table" then
		self:Impale(shot, victim, velocity, impale)
	end

	local carry = projectile and projectile.sever_carry

	if limb and alive and humanoid.Health <= 0 and typeof(carry) == "number" then
		self:CarryLimb(victim, limb, velocity, carry)
	end

	return true
end

function RangedService:Impale(shot, victim: Model, velocity: Vector3, impale)
	local level = Vector3.new(velocity.X, 0, velocity.Z)
	local humanoid = victim:FindFirstChildOfClass("Humanoid")
	local root = victim:FindFirstChild("HumanoidRootPart")
	if level.Magnitude < 1e-3 or not humanoid or not root or not root:IsA("BasePart") then return end

	local direction = level.Unit
	local speed = impale.speed or 0

	if humanoid.Health > 0 then
		getCombatService():ApplyFinisher(victim, direction, {
			speed = speed,
			lift = impale.lift or 0,
			ragdoll = impale.ragdoll or 1,
			spin = impale.spin or 0,
			gravity = impale.gravity,
			recovery = 0,
		})
	else
		Pin.Throw(victim, direction * speed + Vector3.yAxis * (impale.lift or 0))
	end

	local pin = self.Settings.Pin
	if speed <= 0 then return end

	local wall = Pin.Wall(root.Position, direction, speed * pin.Look, pin.Steep)
	if not wall then return end

	task.delay(wall.Distance / speed, Pin.Hold, shot, victim, wall, direction, pin)
end

function RangedService:HandleAimPitch(player: Player, pitch)
	local character = player and player.Character
	if not character or typeof(pitch) ~= "number" or pitch ~= pitch then return end

	local now = os.clock()
	if lastAimPitch[player] and now - lastAimPitch[player] < self.Settings.AimPitchCooldown and pitch ~= 0 then return end

	lastAimPitch[player] = now

	local limit = self.Settings.MaxAimPitch
	character:SetAttribute("ProjectilePitch", math.clamp(pitch, -limit, limit))
end

function RangedService:HandleAimLean(player: Player, lean)
	local character = player and player.Character
	if not character or typeof(lean) ~= "number" or lean ~= lean then return end

	local now = os.clock()
	if lastAimLean[player] and now - lastAimLean[player] < self.Settings.AimLeanCooldown and lean ~= 0 then return end

	lastAimLean[player] = now
	character:SetAttribute("ProjectileLean", if lean == 0 then nil else math.clamp(lean, -1, 1))
end

function RangedService:HandleAimState(player: Player, phase, nocked)
	local character = player and player.Character
	if not character then return end
	if typeof(phase) ~= "string" or not AIM_PHASES[phase] then return end

	local held = CombatConfig:ResolveRanged(character:GetAttribute("EquippedWeapon"))
	local counted = (held and held.thrown ~= nil) or getQuiverService():Phase(player, phase, nocked == true)
	local now = os.clock()
	if lastAimState[player] and now - lastAimState[player] < self.Settings.AimStateCooldown and phase ~= "Idle" then return end

	lastAimState[player] = now

	character:SetAttribute("ProjectileState", phase)

	if not counted then
		character:SetAttribute("ProjectileNocked", nocked == true)
	end

	character:SetAttribute("ProjectileStateAt", workspace:GetServerTimeNow())
end

function RangedService:Init()
	self.ReportShot:Connect(function(player, ...)
		self:HandleShot(player, ...)
	end)

	self.ReportProjectileHit:Connect(function(player, ...)
		self:HandleHit(player, ...)
	end)

	self.AimState:Connect(function(player, ...)
		self:HandleAimState(player, ...)
	end)

	self.AimPitch:Connect(function(player, ...)
		self:HandleAimPitch(player, ...)
	end)

	self.AimLean:Connect(function(player, ...)
		self:HandleAimLean(player, ...)
	end)

	RunService.Heartbeat:Connect(record)

	Players.PlayerRemoving:Connect(function(player)
		shots[player] = nil
		lastShot[player] = nil
		lastAimState[player] = nil
		lastAimPitch[player] = nil
		lastAimLean[player] = nil
	end)
end

return RangedService
