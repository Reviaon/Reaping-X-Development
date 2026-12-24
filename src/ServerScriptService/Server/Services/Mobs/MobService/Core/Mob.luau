local Jloader = require("@game/ReplicatedStorage/JLoader")
local GlobalFunctions = Jloader.GlobalFunctions

local Animation = require("../Body/Animation")
local Blackboard = require("../Brain/Blackboard")
local Gaze = require("../Body/Gaze")
local Healing = require("../Body/Healing")
local Attacks = require("../Combat/Attacks")
local Flight = require("../Body/Movement/Flight")
local Inspect = require("../Inspect")
local Motion = require("../Body/Movement/Motion")
local Notice = require("../Senses/Notice")
local Perception = require("../Senses/Perception")
local Rig = require("../Body/Rig")
local Slope = require("../Body/Slope")
local Spacing = require("../Body/Movement/Spacing")
local Threat = require("../Combat/Threat")
local Travel = require("../Body/Movement/Travel")
local StateMachine = require("../Brain/StateMachine")
local Team = require("../Team")
local Trace = require("../Brain/Trace")
local Tree = require("../Brain/Tree")
local Fire = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Fire")
local Adrenaline = require("@game/ReplicatedStorage/Modules/Client/Controllers/Character/AdrenalineHandler/Config")

local Mob = {}
Mob.__index = Mob

local DISABLING = { IsStunned = true, InPairScene = true, IsRagdolled = true }
local STRIDE = 1.3
local HELD = { InPairScene = true, IsRagdolled = true }
local LAUNCH_STUN_ATTRIBUTE = "LaunchStun"

local random = Random.new()
local serial = 0

local function flat(vector: Vector3): Vector3
	return Vector3.new(vector.X, 0, vector.Z)
end

function Mob.new(kind, model: Model, home: Vector3)
	local now = os.clock()
	local humanoid = model:FindFirstChildOfClass("Humanoid")

	serial += 1

	local self = setmetatable({
		Serial = serial,
		Kind = kind,
		Name = kind.Name,
		Config = kind.Config,
		Tree = kind.Tree,
		Model = model,
		Humanoid = humanoid,
		Root = model.PrimaryPart,
		Home = home,
		Services = GlobalFunctions,
		Trove = GlobalFunctions.Trove.new(),
		Blackboard = Blackboard.new(),
		Ledger = Threat.Ledger(),
		Trace = Trace.new(),
		Target = nil,
		Quiet = false,
		Team = nil,
		FightGroup = nil,
		Moving = false,
		Stopping = false,
		Halted = false,
		Arc = nil,
		Altitude = 0,
		Speed = 0,
		DesiredSpeed = 0,
		FacePoint = nil,
		Destination = nil,
		WrittenHeading = nil,
		Course = nil,
		GazePoint = nil,
		GazeSent = nil,
		Growling = false,
		Slope = nil,
		Nudging = false,
		Separation = Vector3.zero,
		Crowd = nil,
		Tier = nil,
		LastThinkAt = now,
		NextThinkAt = now + random:NextNumber(0, 0.25),
		LastHealth = humanoid.Health,
		HurtAt = nil,
		LastProvoker = nil,
		ShotAt = nil,
		Healing = false,
		Overhead = nil,
		Dead = false,
		Destroyed = false,
	}, Mob)

	self.Facing = Rig.Facing(self.Root)
	self.Body = Rig.Body(model)

	if self.Facing then
		self.Facing.CFrame = self.Root.CFrame.Rotation
		self.Facing.Enabled = true
	end

	if self.Config.launch_stun then
		model:SetAttribute(LAUNCH_STUN_ATTRIBUTE, self.Config.launch_stun)
	end

	if self.Config.ragdoll and self.Config.ragdoll.knockdown then
		GlobalFunctions.BoneRagdollService.Register(model, self.Config.ragdoll)
	end

	self.Machine = StateMachine.new(self)
	self.Animation = self.Trove:Add(Animation.new(self))
	self.Died = self.Trove:Add(GlobalFunctions.Signal.new())
	self.Destroying = self.Trove:Add(GlobalFunctions.Signal.new())

	self.Trove:Connect(humanoid.Died, function()
		self:Die()
	end)

	self.Trove:Connect(model:GetAttributeChangedSignal(GlobalFunctions.BoneRagdollService.Settings.Attribute), function()
		self.Animation:SetLimp(model:GetAttribute(GlobalFunctions.BoneRagdollService.Settings.Attribute) == true)
	end)

	self.Trove:Connect(humanoid.HealthChanged, function(health)
		local reactions = self.Config.hurt_animations

		if health < self.LastHealth and health > 0 then
			self.HurtAt = os.clock()

			if reactions and #reactions > 0 and not self:IsArmored() and not Fire.IsSear(model, health) then
				self.Animation:PlayReaction(self.Animation:Variant(reactions[random:NextInteger(1, #reactions)]))
			end

			task.defer(function()
				if self.Dead or self:Provoker() then return end
				if self.ShotAt and os.clock() - self.ShotAt < 0.5 then return end

				local nearest = Perception.NearestPlayer(self.Root.Position, self:Setting("lose_range"))

				if nearest then
					self:Provoke(nearest)
				end
			end)
		end

		self.LastHealth = health
	end)

	self.Trove:Connect(model.AncestryChanged, function()
		if not model:IsDescendantOf(game) then
			self:Destroy()
		end
	end)

	return self
end

function Mob:Setting(key: string | number): any
	if typeof(key) == "number" then return key end

	local value = self.Config[key]

	if value == nil then
		error(`[MobService] {self.Name} has no "{tostring(key)}" in its MobLibrary entry.`, 2)
	end

	return value
end

local function aim(self, target: Model?)
	self.Target = target
	self.Model:SetAttribute(Adrenaline.TargetAttribute, if target and not self.Quiet then target:GetAttribute(Adrenaline.IdAttribute) or target.Name else nil)
end

function Mob:GetTarget(): Model?
	if self.Target and not Perception.IsValidTarget(self.Target) then
		aim(self, nil)
	end

	return self.Target
end

function Mob:Fight()
	return Team.Fight(self, if self.Dead then nil else self:GetTarget())
end

function Mob:SetTarget(target: Model?, quiet: boolean?)
	if target ~= self.Target then
		Team.Fight(self, nil)
	end

	if target and not self.Target then
		self.Blackboard.AggroAt = os.clock()
	end

	if target and not quiet and (self.Quiet or not self.Target) then
		Notice.Show(self, target)
	end

	self.Quiet = quiet == true
	aim(self, target)
end

function Mob:Provoke(attacker: Model, damage: number?)
	if self.Dead or not Perception.IsValidTarget(attacker) then return end

	Threat.Hit(self, attacker, damage)
	self.LastProvoker = attacker
	self.Blackboard.Returning = false
	self.Blackboard.Retreating = false
end

function Mob:Provoker(): Model?
	return Threat.Focus(self)
end

function Mob:Calm()
	Threat.Clear(self)
end

function Mob:TargetRoot(): BasePart?
	return Perception.RootOf(self:GetTarget())
end

function Mob:TargetDistance(): number?
	local root = self:TargetRoot()
	return root and (root.Position - self.Root.Position).Magnitude
end

function Mob:LeadPoint(seconds: number): Vector3
	local root = self:TargetRoot()
	if not root then return self.Root.Position end

	local velocity = root.AssemblyLinearVelocity

	return root.Position + Vector3.new(velocity.X, 0, velocity.Z) * seconds
end

function Mob:EngagePoint(target: Vector3, distance: number?): Vector3
	local config = self.Config
	local offset = target - self.Root.Position
	local planar = Vector3.new(offset.X, 0, offset.Z)

	if planar.Magnitude <= 1e-3 then return target end

	local engage = distance or config.engage_distance or config.attack.reach

	return target - planar.Unit * math.min(engage, planar.Magnitude)
end

function Mob:Burst(speed: number, unbraked: number?)
	self.Speed = math.max(self.Speed, speed)

	if unbraked then
		self.FreeUntil = os.clock() + unbraked
	end
end

function Mob:Coast(distance: number?, settle: number?)
	self.Overrun = if distance and distance > 0 then distance else nil
	self.Settle = if self.Overrun then settle else nil
end

function Mob:CoastOut(): boolean
	return Motion.Coast(self)
end

function Mob:Surge(peak: number, duration: number, ease: number?, rise: number?)
	self.Surging = { Peak = peak, Duration = math.max(duration, 1e-3), Ease = ease or 0, Rise = rise or 0, At = os.clock() }
end

function Mob:DistanceTo(position: Vector3): number
	return flat(position - self.Root.Position).Magnitude
end

function Mob:Reach(least: number): number
	local turning = Travel.On(self)
	if not turning then return least end

	local thought = if self.Tier then self.Tier.interval else 0

	return math.max(least, turning.radius, self.Speed * thought * STRIDE)
end

function Mob:HomeDistance(): number
	return self:DistanceTo(self.Home)
end

function Mob:IsArmored(): boolean
	local machine = self.Machine
	return machine ~= nil and machine.State ~= nil and machine.State.Armored == true and not machine:IsDone()
end

function Mob:IsDisabled(): boolean
	if self.Humanoid.Health <= 0 then return true end

	local armored = self:IsArmored()

	if GlobalFunctions.StatusService:CheckStatuses(self.Model, if armored then HELD else DISABLING) then return true end
	if armored then return false end

	local recipe = GlobalFunctions.KnockbackService.Active(self.Model)

	return recipe ~= nil and not recipe.steer
end

function Mob:MoveTo(position: Vector3, speedKey: string | number)
	local properties = GlobalFunctions.StatusService:ResolveProperties(self.Model, { WalkSpeed = self:Setting(speedKey) })

	self.Moving = true
	self.Stopping = false
	self.Nudging = false

	local turning = Travel.On(self)
	local destination = position + Spacing.Steer(self.Separation) * (if turning then turning.yield else 1)

	self.Destination = destination
	self.DesiredSpeed = math.max(0, properties.WalkSpeed)

	if not turning then
		self.Humanoid:MoveTo(destination)
	end
end

function Mob:Stop()
	if not self.Moving then return end

	self.DesiredSpeed = 0
	self.Stopping = true
end

function Mob:Halt()
	self.Halted = true
	self.Surging = nil
	self.Overrun = nil
	self.Settle = nil
	self.Coasting = nil
	self.Moving = false
	self.Stopping = false
	self.DesiredSpeed = 0
	self.Speed = 0
	self.FacePoint = nil
	self.Destination = nil
	self.Humanoid.WalkSpeed = 0
	self.Humanoid:MoveTo(self.Root.Position)

	if self.Facing then
		self.Facing.Enabled = false
	end
end

function Mob:Resume()
	if not self.Halted then return end

	self.Halted = false

	if self.Facing then
		self.WrittenHeading = nil
		self.Facing.CFrame = self.Root.CFrame.Rotation
		self.Facing.Enabled = true
	end
end

function Mob:Face(position: Vector3)
	self.FacePoint = position
end

function Mob:Unface()
	self.FacePoint = nil
end

function Mob:KeepSpace()
	if self.Halted then return end

	local crowded = self.Separation.Magnitude > Spacing.Settings.NudgeThreshold

	if crowded and (not self.Moving or self.Stopping or self.Nudging) then
		self:MoveTo(self.Root.Position, "walk_speed")
		self.Nudging = true
		self.Humanoid:MoveTo(self.Destination)
	elseif self.Nudging and not crowded then
		self.Nudging = false
		self:Stop()
	end
end

function Mob:Step(dt: number)
	if self.Dead then return end

	Flight.Step(self, dt)
	Motion.Step(self, dt)
end

function Mob:LeaveTeam()
	Team.Fight(self, nil)

	local team = self.Team
	if not team then return end

	self.Team = nil
	team:Leave(self)
end

function Mob:Strike(attack): number
	return Attacks.Strike(self, attack)
end

function Mob:Think(dt: number)
	if self.Dead then return end

	self.Separation = if self.Crowd then Spacing.Push(self, self.Crowd) else Vector3.zero

	Gaze.Begin(self)
	Tree.Tick(self.Tree, self, dt)
	Notice.Confuse(self)
	self.Machine:Update(dt)
	Gaze.Publish(self)
	Slope.Step(self)
	Healing.Step(self, dt)
	self:KeepSpace()
	self.Animation:UpdateLocomotion()
	Inspect.Publish(self)
end

function Mob:Die()
	if self.Dead then return end

	self.Dead = true
	Slope.Drop(self)
	self.Machine:Exit()
	self:Halt()
	self:LeaveTeam()

	if self.Config.ragdoll then
		GlobalFunctions.BoneRagdollService.Build(self.Model, self.Config.ragdoll)
	end

	self.Animation:StopAll()
	Inspect.Publish(self)
	self.Died:Fire(self)

	self.Trove:Add(task.delay(self.Config.corpse_time or 0, function()
		self:Destroy()
	end))
end

function Mob:Destroy()
	if self.Destroyed then return end

	local model = self.Model
	local services = GlobalFunctions

	self.Destroyed = true
	self.Dead = true
	Slope.Drop(self)
	self.Machine:Exit()
	self:LeaveTeam()
	self.Destroying:Fire(self)

	services.ServerController:ClearCharacter(model)
	services.AnimatorService:RemoveProfile(model)
	services.CooldownService:RemoveProfile(model)
	services.StatusService:RemoveProfile(model)

	self.Trove:Destroy()

	if model.Parent then
		model:Destroy()
	end

	self.Target = nil
	table.clear(self.Blackboard)
end

return Mob
