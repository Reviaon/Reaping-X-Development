local Players = game:GetService("Players")
local Jloader = require("@game/ReplicatedStorage/JLoader")
local GlobalFunctions = Jloader.GlobalFunctions

local CombatService = Jloader.CreateService({
	Name = script.Name,
	Signals = {
		Remote = { "ReportHit", "Knockback", "ReportRoot", "ReportLunge", "ReportDive", "ReportRoll", "ReportSwing", "Launch", "KnockbackCancel" },
		Basic = { "Provoked", "Swung", "Dived", "Rolled" },
	},
})

local CombatConfig = require("@game/ReplicatedStorage/Modules/Client/Controllers/Character/CombatHandler/Config")
local Hitstun = require("@game/ReplicatedStorage/Modules/Client/Controllers/Character/CombatHandler/Hitstun")
local WeaponTiers = require("@game/ReplicatedStorage/Libraries/TierLibrary/WeaponTiers")
local DiveConfig = require("@game/ReplicatedStorage/Modules/Client/Controllers/Character/MovementHandler/@Components/DiveComponent/Config")

CombatService.Settings = {
	--@ Studs from the attacker's root to the victim's body. A hit reported from further is dropped as implausible.
	MaxReportDistance = 60,

	--@ Seconds. Floor on how often one attacker may report a hit on the same victim.
	ReportCooldown = 0.05,

	--@ Seconds. Floor on how often one player's root report is accepted.
	RootReportCooldown = 0.05,

	--@ Seconds. Floor on how often one player's lunge report is relayed.
	LungeReportCooldown = 0.1,

	--@ Hit immunity after a ragdoll, through the get-up clip and the finisher's `recovery` after it; the victim loses it once one of their own hits lands or they dive.
	RecoveryStatus = "IsRecovering",

	--@ RecoveryService source whose get-up lock the immunity waits out.
	GetUpSource = "Ragdoll",

	--@ Universal hit immunity; a dive applies it for its first DiveConfig.IFrames seconds.
	IFrameStatus = "IFrames",

	--@ Seconds. A dive report is accepted this much sooner than the dive's own cooldown, for jitter.
	DiveReportLeniency = 0.2,

	--@ Seconds. Floor on how often one player's landing roll is accepted.
	RollReportCooldown = 0.8,

	--@ A finisher on a rig with no ragdoll slides it along the ground at the finisher's speed instead; a mob whose `ragdoll` has `knockdown` is bone-ragdolled (BoneRagdollService).
	GroundLaunch = {
		Duration = 0.9, --@ Seconds the slide lasts while its speed decays to zero
		RampIn = 0.05, --@ Seconds to reach full speed
		StunAttribute = "LaunchStun", --@ Number attribute capping the stun on the victim (mobs set it from launch_stun)
	},
}

local lastReport = {}
local lastRootReport = {}
local lastLungeReport = {}
local lastDiveReport = {}
local lastRollReport = {}

local effectRelay = nil

local function getEffectRelay()
	effectRelay = effectRelay or Jloader.GetService("EffectService")
	return effectRelay
end

local blockService = nil

local function getBlockService()
	blockService = blockService or Jloader.GetService("BlockService")
	return blockService
end

local function livingFolder()
	local world = workspace:FindFirstChild("World")
	return world and world:FindFirstChild("Live")
end

local function rootOf(character)
	return character and character:FindFirstChild("HumanoidRootPart")
end

function CombatService:ResolveKnockback(weaponId: string, comboIndex: number)
	local weaponConfig = CombatConfig.WeaponConfig[weaponId]
	if not weaponConfig then return nil end

	local timing = CombatConfig:ResolveAttackTiming(nil, comboIndex, weaponConfig)
	local knockback = timing.knockback

	if not knockback or knockback.enabled == false then return nil end

	return knockback
end

function CombatService:ResolveFinisher(weaponId: string, comboIndex: number)
	local weaponConfig = CombatConfig.WeaponConfig[weaponId]
	if not weaponConfig then return nil end

	return CombatConfig:ResolveAttackTiming(nil, comboIndex, weaponConfig).finisher
end

function CombatService:ApplyGroundLaunch(victim: Model, direction: Vector3, finisher): boolean
	local KnockbackService = GlobalFunctions.KnockbackService
	local launch = self.Settings.GroundLaunch

	local recipe = KnockbackService.Build(victim, direction, {
		speed = finisher.speed,
		duration = launch.Duration,
		falloff = launch.Duration,
		rampIn = launch.RampIn,
	}, nil)

	if not recipe then return false end

	local cap = victim:GetAttribute(launch.StunAttribute)
	local stun = if typeof(cap) == "number" then math.min(cap, finisher.ragdoll) else finisher.ragdoll

	GlobalFunctions.StatusService:ApplyStatus(victim, "IsStunned", true, stun)

	self.Knockback:FireAll(victim, recipe)
	KnockbackService.Apply(victim, recipe)

	return true
end

function CombatService:GrantRecovery(victim: Model, finisher)
	if finisher.recovery <= 0 then return end

	local RecoveryService = GlobalFunctions.RecoveryService
	local source = self.Settings.GetUpSource

	RecoveryService.LockTime(victim, source)

	task.delay(finisher.ragdoll, function()
		if not victim.Parent or not GlobalFunctions.StatusService:IsAlive(victim) then return end

		local getUp = RecoveryService.LockTime(victim, source)

		GlobalFunctions.StatusService:ApplyStatus(victim, self.Settings.RecoveryStatus, true, getUp + finisher.recovery)
	end)
end

function CombatService:ApplyBoneLaunch(victim: Model, velocity: Vector3, finisher): boolean
	if not GlobalFunctions.BoneRagdollService.Knockdown(victim, finisher.ragdoll, velocity, finisher.spin, finisher.gravity) then return false end

	GlobalFunctions.StatusService:ApplyStatus(victim, GlobalFunctions.RagdollService.Settings.Status, true, finisher.ragdoll)
	GlobalFunctions.StatusService:ApplyStatus(victim, "IsStunned", true, finisher.ragdoll)
	self:GrantRecovery(victim, finisher)

	return true
end

function CombatService:ApplyFinisher(victim: Model, direction: Vector3, finisher)
	local RagdollService = GlobalFunctions.RagdollService
	local TrajectoryService = GlobalFunctions.TrajectoryService
	local root = rootOf(victim)
	local velocity = direction * finisher.speed + Vector3.yAxis * finisher.lift

	GlobalFunctions.PairSceneService:TakeHit(victim, true)
	GlobalFunctions.KnockbackService.Cancel(victim)

	if not RagdollService.Setup(victim) then
		if GlobalFunctions.BoneRagdollService.CanKnockdown(victim) then
			return self:ApplyBoneLaunch(victim, velocity, finisher)
		end

		return self:ApplyGroundLaunch(victim, direction, finisher)
	end

	local landing = TrajectoryService.PredictLanding(root.Position, velocity, root.Size)

	if not RagdollService.Ragdoll(victim, finisher.ragdoll, finisher.gravity) then return false end

	GlobalFunctions.StatusService:ApplyStatus(victim, "IsStunned", true, finisher.ragdoll)
	self:GrantRecovery(victim, finisher)

	if landing then
		landing.At = workspace:GetServerTimeNow() + landing.Time

		task.delay(landing.Time, function()
			TrajectoryService.Landed:Fire(victim, landing)
		end)
	end

	local motion = { spin = finisher.spin }
	local carried = GlobalFunctions.PairSceneService.Carry(victim, velocity, landing, motion)

	self.Launch:FireAll(victim, velocity, landing, motion)

	if not carried and not Players:GetPlayerFromCharacter(victim) then
		RagdollService.Launch(victim, velocity, finisher.spin)
	end

	return true
end

function CombatService:CanHit(attacker: Model, victim: Model, profile, unblockable: boolean?): boolean
	profile = profile or GlobalFunctions.ServerController:GetProfile(victim)
	if not profile then return false end

	if not rootOf(attacker) or not rootOf(victim) then return false end
	if not GlobalFunctions.StatusService:IsAlive(victim) then return false end
	if GlobalFunctions.StatusService:IsHitImmune(victim) then return false end
	if GlobalFunctions.StatusService:IsHitYielded(attacker) then return false end
	if unblockable then return true end
	if getBlockService():HasPriority(victim, attacker) then
		if GlobalFunctions.DebugService.IsEnabled() then
			warn(`[Block] {victim.Name}'s counter outranks {attacker.Name}: hit refused`)
		end

		return false
	end
	if getBlockService():Absorb(attacker, victim) then return false end

	return true
end

local THROW_DIRECTIONS = {
	Left = function(frame: CFrame) return -frame.RightVector end,
	Right = function(frame: CFrame) return frame.RightVector end,
	Forward = function(frame: CFrame) return frame.LookVector end,
	Back = function(frame: CFrame) return -frame.LookVector end,
}

function CombatService:ApplyThrow(thrower: Model, victim: Model, throw): boolean
	local throwerRoot, victimRoot = rootOf(thrower), rootOf(victim)
	if not throwerRoot or not victimRoot then return false end
	if not GlobalFunctions.StatusService:IsAlive(victim) then return false end

	local pick = THROW_DIRECTIONS[throw.Direction]
	local direction = if pick then pick(throwerRoot.CFrame) else GlobalFunctions.PositionService.Aim(thrower, victim)
	direction = Vector3.new(direction.X, 0, direction.Z)

	if direction.Magnitude <= 0 then return false end
	if not self:ApplyFinisher(victim, direction.Unit, throw.Launch) then return false end

	if throw.Damage and throw.Damage > 0 then
		self:SceneStrike(victim, { Damage = throw.Damage })
	end

	return true
end

function CombatService:ApplyLaunch(attacker: Model, victim: Model, launch): boolean
	if not self:CanHit(attacker, victim) then return false end

	local direction = GlobalFunctions.PositionService.Aim(attacker, victim)
	if direction.Magnitude <= 0 then return false end

	return self:ApplyFinisher(victim, direction, launch)
end

function CombatService:ApplyKnockback(attacker: Model, victim: Model, profile, weaponId: string, comboIndex: number, hitstun: number?, unblockable: boolean?)
	if not self:CanHit(attacker, victim, profile, unblockable) then return false end

	local direction, away = GlobalFunctions.PositionService.Aim(attacker, victim)
	if direction.Magnitude <= 0 then return false end

	local finisher = self:ResolveFinisher(weaponId, comboIndex)

	if finisher then
		return self:ApplyFinisher(victim, direction, finisher)
	end

	--@ Still held in a pair scene that lets it be hit: the hit lands without moving it
	if GlobalFunctions.PairSceneService:TakeHit(victim, false) then return true end

	local knockback = self:ResolveKnockback(weaponId, comboIndex)
	if not knockback then return false end

	local KnockbackService = GlobalFunctions.KnockbackService

	--@ away runs attacker -> victim, so the victim looks back along it.
	local facing = knockback.face ~= false and -away or nil

	local recipe = KnockbackService.Build(victim, direction, {
		speed = knockback.speed,
		duration = knockback.duration,
		falloff = knockback.falloff,
		rampIn = knockback.rampIn,
		distance = knockback.distance,
		priority = knockback.priority,
	}, facing)

	if not recipe then return false end

	self:Stun(victim, hitstun or Hitstun.Resolve(weaponId, comboIndex))

	--@ Every client draws it; the server drives only what it owns. Fired before Apply so the
	--@ recipe is serialised exactly as built.
	self.Knockback:FireAll(victim, recipe)
	KnockbackService.Apply(victim, recipe)

	return true
end

function CombatService:BroadcastHit(attacker: Model, victim: Model, weaponId: string, comboIndex: number, except: Player?, contact)
	local weaponConfig = CombatConfig.WeaponConfig[weaponId]
	local hitbox = weaponConfig and CombatConfig:ResolveAttackTiming(nil, comboIndex, weaponConfig).hitbox
	local payload = GlobalFunctions.AttackService:HitPayload(attacker, victim, hitbox and hitbox.effect, weaponId, comboIndex)
	local relay = getEffectRelay()

	if typeof(contact) == "table" then
		payload.Info.Point = contact.Point
		payload.Info.Normal = contact.Normal
		payload.Info.Head = contact.Head == true or nil
	end

	if except then
		relay.CreateVisual:FireExcept(except, payload)
	else
		relay.CreateVisual:FireAll(payload)
	end
end

--@ The weapon's base damage, multiplied by the tier of what the attacker is holding. The tier is the
--@ attribute the server set on equip, so a client can't claim a better one. A shot lands after its
--@ attacker may have switched or thrown that weapon, so it brings its own Tier (and Damage) as `strike`.
function CombatService:ApplyDamage(attacker: Model, victim: Model, weaponId: string, comboIndex: number, strike: { Tier: string?, Damage: number?, Multiplier: number? }?): number
	local weaponConfig = CombatConfig.WeaponConfig[weaponId]
	local humanoid = victim:FindFirstChildOfClass("Humanoid")

	if not weaponConfig or not humanoid then return 0 end

	local tierName = if strike then strike.Tier else attacker:GetAttribute(WeaponTiers.EquippedAttribute)
	local tier = if tierName ~= nil then WeaponTiers.Tiers[tierName] else nil
	local base = strike and strike.Damage or CombatConfig:ResolveAttackTiming(nil, comboIndex, weaponConfig).damage
	local damage = base * (tier and tier.Damage or 1) * (strike and strike.Multiplier or 1)

	if damage > 0 then
		humanoid:TakeDamage(damage)
	end

	return damage
end

function CombatService:LandHit(attacker: Model, victim: Model, profile, weaponId: string, comboIndex: number, except: Player?, contact, unblockable: boolean?, strike: { Tier: string?, Damage: number?, Multiplier: number? }?)
	if not self:ApplyKnockback(attacker, victim, profile, weaponId, comboIndex, nil, unblockable) then return false end

	local struck = victim:FindFirstChildOfClass("Humanoid")
	local alive = struck ~= nil and struck.Health > 0
	local damage = self:ApplyDamage(attacker, victim, weaponId, comboIndex, strike)

	local recovery = self.Settings.RecoveryStatus

	if attacker:GetAttribute(recovery) ~= nil then
		GlobalFunctions.StatusService:RemoveStatus(attacker, recovery)
	end

	Jloader.GetService("GetUpService"):Break(victim)

	self:BroadcastHit(attacker, victim, weaponId, comboIndex, except, contact)
	self.Provoked:Fire(attacker, victim, damage, contact, { Weapon = weaponId, Alive = alive })

	return true
end

function CombatService:ResolveLunge(weaponId: string, comboIndex: number)
	local weaponConfig = CombatConfig.WeaponConfig[weaponId]
	if not weaponConfig then return nil end

	local timing = CombatConfig:ResolveAttackTiming(nil, comboIndex, weaponConfig)
	local impulse = timing.impulse
	if not impulse then return nil end

	return {
		speed = impulse.speed,
		duration = impulse.duration,
		falloff = impulse.falloff,
		rampIn = impulse.rampIn,
		distance = impulse.distance,
		priority = timing.impulse_priority,
	}
end

--@ Observers draw a lunge the way they draw a knockback: a straight recipe from the attacker's
--@ reference position along the cue direction, settling onto replicated position as it slows. The
--@ attacker's own client keeps its steered drive and is left out of the broadcast.
function CombatService:BroadcastLunge(attacker: Model, direction: Vector3, weaponId: string, comboIndex: number, except: Player?)
	local impulse = self:ResolveLunge(weaponId, comboIndex)
	if not impulse then return false end

	local KnockbackService = GlobalFunctions.KnockbackService
	local recipe = KnockbackService.Compose(attacker, direction, impulse, nil, KnockbackService.Active(attacker))
	if not recipe then return false end

	if except then
		self.Knockback:FireExcept(except, attacker, recipe)
	else
		self.Knockback:FireAll(attacker, recipe)
	end

	return true
end

function CombatService:HandleLungeReport(player: Player, weaponId, comboIndex, payload)
	local character = player and player.Character
	if not character or not rootOf(character) then return end

	if typeof(weaponId) ~= "string" then return end
	if typeof(comboIndex) ~= "number" or comboIndex < 1 then return end
	if typeof(payload) ~= "table" then return end

	local numbers = table.create(3)

	for index = 1, 3 do
		local value = tonumber(payload[index])
		if not value or value ~= value or math.abs(value) == math.huge then return end
		numbers[index] = value
	end

	local direction = Vector3.new(numbers[1], 0, numbers[3])
	if direction.Magnitude <= 1e-3 then return end

	local now = os.clock()
	local last = lastLungeReport[player]

	if last and now - last < self.Settings.LungeReportCooldown then return end

	lastLungeReport[player] = now

	self:BroadcastLunge(character, direction.Unit, weaponId, math.floor(comboIndex), player)
end

function CombatService:HandleDiveReport(player: Player)
	local settings = self.Settings
	local StatusService = GlobalFunctions.StatusService

	local character = player and player.Character
	if not character or not rootOf(character) then return end
	if not StatusService:IsAlive(character) or StatusService:IsHitYielded(character) then return end
	if StatusService:CheckStatuses(character, { ComboLocked = true }) then return end

	local now = os.clock()
	local last = lastDiveReport[player]

	if last and now - last < DiveConfig.Cooldown - settings.DiveReportLeniency then return end

	lastDiveReport[player] = now

	if character:GetAttribute(settings.RecoveryStatus) ~= nil then
		StatusService:RemoveStatus(character, settings.RecoveryStatus)
	end

	if DiveConfig.IFrames > 0 then
		StatusService:ApplyStatus(character, settings.IFrameStatus, true, DiveConfig.IFrames)
	end

	self.Dived:Fire(character)
end

function CombatService:HandleRollReport(player: Player)
	local character = player and player.Character
	if not character or not rootOf(character) or not GlobalFunctions.StatusService:IsAlive(character) then return end

	local now = os.clock()
	if now - (lastRollReport[player] or 0) < self.Settings.RollReportCooldown then return end

	lastRollReport[player] = now
	self.Rolled:Fire(character)
end

function CombatService:HandleSwingReport(player: Player, weaponId, comboIndex)
	local character = player and player.Character
	if not character or not rootOf(character) then return end

	if typeof(weaponId) ~= "string" then return end
	if typeof(comboIndex) ~= "number" or comboIndex < 1 then return end
	if GlobalFunctions.StatusService:IsHitYielded(character) then return end

	local weaponConfig = CombatConfig.WeaponConfig[weaponId]
	if not weaponConfig then return end

	local timing = CombatConfig:ResolveAttackTiming(nil, math.floor(comboIndex), weaponConfig)

	getBlockService():BeginSwing(character, timing.duration)
	self.Swung:Fire(character, weaponId, comboIndex)
end

function CombatService:HandleRootReport(player: Player, payload)
	local character = player and player.Character
	if not character then return end

	local now = os.clock()
	local last = lastRootReport[player]

	if last and now - last < self.Settings.RootReportCooldown then return end

	lastRootReport[player] = now

	GlobalFunctions.PositionService.Accept(character, payload)
end

function CombatService:HandleReport(player: Player, victim, weaponId, comboIndex, attackerRoot)
	local settings = self.Settings

	local attacker = player and player.Character
	if not attacker then return end

	if typeof(victim) ~= "Instance" or not victim:IsA("Model") then return end
	if victim == attacker then return end
	if not victim:FindFirstChildOfClass("Humanoid") then return end
	if GlobalFunctions.StatusService:IsMeleeImmune(victim) then return end

	local living = livingFolder()
	if not living or not victim:IsDescendantOf(living) then return end

	if typeof(weaponId) ~= "string" then return end
	if typeof(comboIndex) ~= "number" or comboIndex < 1 then return end

	local attackerRootPart = rootOf(attacker)
	local victimRootPart = rootOf(victim)
	if not attackerRootPart or not victimRootPart then return end

	if GlobalFunctions.PositionService.SurfaceDistance(attackerRootPart.Position, victim) > settings.MaxReportDistance then
		return
	end

	local profile = GlobalFunctions.ServerController:GetProfile(victim)
	if not profile then return end

	local now = os.clock()
	local key = tostring(player.UserId) .. "|" .. tostring(profile.Id)

	if lastReport[key] and now - lastReport[key] < settings.ReportCooldown then
		return
	end

	lastReport[key] = now

	if attackerRoot ~= nil then
		GlobalFunctions.PositionService.Accept(attacker, attackerRoot)
	end

	self:LandHit(attacker, victim, profile, weaponId, math.floor(comboIndex), player)
end

function CombatService:CancelKnockback(victim: Model)
	GlobalFunctions.KnockbackService.Cancel(victim)
	self.KnockbackCancel:FireAll(victim)
end

function CombatService:Stun(victim: Model, seconds: number?)
	if not seconds or seconds <= 0 then return end

	GlobalFunctions.StatusService:ApplyStatus(victim, "IsStunned", true, seconds)
	getBlockService():Lock(victim, seconds)
end

function CombatService:SceneStrike(target: Model, hit, attacker: Model?)
	local humanoid = target:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then return end

	if hit.Damage > 0 then
		humanoid:TakeDamage(hit.Damage)
	end

	if not attacker then return end

	local weaponId = hit.Weapon or "Melee"
	local comboIndex = hit.Combo or 1
	local weaponConfig = CombatConfig.WeaponConfig[weaponId]
	local hitbox = weaponConfig and CombatConfig:ResolveAttackTiming(nil, comboIndex, weaponConfig).hitbox
	local payload = GlobalFunctions.AttackService:HitPayload(attacker, target, hitbox and hitbox.effect, weaponId, comboIndex)

	payload.Info.Still = true
	getEffectRelay().CreateVisual:FireAll(payload)
end

function CombatService:Init()
	self.ReportHit:Connect(function(player, victim, weaponId, comboIndex, attackerRoot)
		self:HandleReport(player, victim, weaponId, comboIndex, attackerRoot)
	end)

	self.ReportRoot:Connect(function(player, payload)
		self:HandleRootReport(player, payload)
	end)

	self.ReportLunge:Connect(function(player, weaponId, comboIndex, payload)
		self:HandleLungeReport(player, weaponId, comboIndex, payload)
	end)

	self.ReportDive:Connect(function(player)
		self:HandleDiveReport(player)
	end)

	self.ReportRoll:Connect(function(player)
		self:HandleRollReport(player)
	end)

	self.ReportSwing:Connect(function(player, weaponId, comboIndex)
		self:HandleSwingReport(player, weaponId, comboIndex)
	end)

	GlobalFunctions.PairSceneService.Launched:Connect(function(scene, character, partner)
		local throw = scene.Definition.Throw

		if throw then
			self:ApplyThrow(partner, character, throw)
		end
	end)

	GlobalFunctions.PairSceneService.Struck:Connect(function(_, attacker, target, hit)
		self:SceneStrike(target, hit, attacker)
	end)

	Players.PlayerRemoving:Connect(function(player)
		local prefix = tostring(player.UserId) .. "|"

		for key in lastReport do
			if string.sub(key, 1, #prefix) == prefix then
				lastReport[key] = nil
			end
		end

		lastRootReport[player] = nil
		lastLungeReport[player] = nil
		lastDiveReport[player] = nil
		lastRollReport[player] = nil

		if player.Character then
			GlobalFunctions.PositionService.Clear(player.Character)
		end
	end)
end

return CombatService
