--@ Sliding
local RunService = game:GetService("RunService")

local Config = require("@self/Config")
local Types = require("@self/Types")
local Motion = require("@self/Motion")
local Feel = require("@self/Feel")

type State = Types.State
type Reason = Types.Reason

local SlideComponent = {}

local SCOPE = "Slide"

local function scope(controller): { active: State?, readyAt: number? }
	return controller:Scope(SCOPE)
end

local function createVelocity(controller, root: BasePart): LinearVelocity
	local velocity = Instance.new("LinearVelocity")
	velocity.Name = controller.PhysicsService.ImpulseName
	velocity:SetAttribute(controller.PhysicsService.ImpulsePriorityAttribute, Config.ImpulsePriority)

	velocity.Attachment0 = controller.PhysicsService.ImpulseAttachment(root)
	velocity.RelativeTo = Enum.ActuatorRelativeTo.World
	velocity.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
	velocity.ForceLimitMode = Enum.ForceLimitMode.PerAxis
	velocity.MaxAxesForce = Vector3.new(1, 0, 1) * root.AssemblyMass * Config.ForcePerMass

	return velocity
end

local function blendOut(state: State)
	local velocity = state.velocity
	local humanoid = state.humanoid
	local from = state.direction * state.speed
	local began = os.clock()
	local connection: RBXScriptConnection

	connection = RunService.Heartbeat:Connect(function()
		local alpha = (os.clock() - began) / Config.BlendOut.Time

		if alpha >= 1 or velocity.Parent ~= state.root or humanoid.Health <= 0 then
			connection:Disconnect()
			velocity:Destroy()
			return
		end

		local walk = Motion.Flat(humanoid.MoveDirection) * humanoid.WalkSpeed
		velocity.VectorVelocity = from:Lerp(walk, 1 - (1 - alpha) ^ 2)
	end)
end

local function dust(state: State, on: boolean)
	if Config.Dust == "" then return end

	state.controller.AttackService:BroadcastVisual(state.controller, {
		Effect = Config.Dust,
		Info = { Character = state.character, On = on },
	})
end

local function finish(state: State, reason: Reason, notify: boolean, fade: number?)
	if state.finished then return end

	state.finished = true
	state.trove:Destroy()
	dust(state, false)

	if Config.BlendOut.On[reason] and state.velocity.Parent == state.root then
		blendOut(state)
	else
		state.velocity:Destroy()
	end

	local controller = state.controller
	local character = state.character
	local slot = scope(controller)

	Feel.Stop(state, fade or (if reason == "Jump" then Config.JumpFade else Config.StopFade))

	controller.StatusService:RemoveStatus(character, Config.Status, Config.Source)
	controller.StatusService:RemoveStatus(character, "NoRotate", Config.Source)

	if slot.active == state then
		slot.active = nil
		slot.readyAt = os.clock() + Config.Cooldown
	end

	if notify and state.onEnd then
		state.onEnd(reason)
	end
end

local function step(state: State, dt: number)
	if state.finished then return end

	local controller = state.controller

	if not state.root.Parent or state.humanoid.Health <= 0 then
		finish(state, "Gone", true)
		return
	end

	if controller.StatusService:CheckStatuses(state.character, Config.CancelOn)
		or state.velocity.Parent ~= state.root
	then
		finish(state, "Cancel", true)
		return
	end

	local now = os.clock()
	local hit = Motion.Probe(state)

	if hit then
		state.grounded = now

		local reason = Motion.Step(state, dt, hit)

		if reason then
			finish(state, reason, true)
			return
		end
	elseif now - state.grounded > Config.AirGrace then
		finish(state, "Air", true)
		return
	end

	Motion.Face(state, dt)
	Feel.Step(state, dt)

	state.velocity.VectorVelocity = state.direction * state.speed
end

function SlideComponent:Init()
end

function SlideComponent:IsActive(controller): boolean
	return scope(controller).active ~= nil
end

function SlideComponent:CanActivate(controller): boolean
	local character = controller.Character
	local humanoid = controller.Humanoid
	local root = controller.HumanoidRootPart

	if not (character and humanoid and root) or humanoid.Health <= 0 then return false end
	if scope(controller).active or os.clock() < (scope(controller).readyAt or 0) then return false end
	if humanoid.FloorMaterial == Enum.Material.Air or humanoid.MoveDirection.Magnitude <= 0 then return false end

	if controller.StatusService:CheckStatuses(character, Config.CancelOn)
		or controller.StatusService:IsHitYielded(character)
		or controller.StatusService:IsActionLocked(character)
	then
		return false
	end

	return Motion.Flat(root.AssemblyLinearVelocity).Magnitude >= Config.MinEntrySpeed
end

function SlideComponent:Activate(controller, _fade: number?, onEnd: ((reason: Reason) -> ())?): boolean
	if not SlideComponent:CanActivate(controller) then return false end

	local character = controller.Character
	local humanoid = controller.Humanoid
	local root = controller.HumanoidRootPart
	local run = Motion.Flat(root.AssemblyLinearVelocity)
	local look = Motion.UnitOr(Motion.Flat(root.CFrame.LookVector), Vector3.zAxis)
	local now = os.clock()

	local state: State = {
		controller = controller,
		character = character,
		humanoid = humanoid,
		root = root,
		params = Motion.Params(character),

		velocity = createVelocity(controller, root),
		trove = controller.Trove.new(),

		direction = Motion.UnitOr(run, look),
		speed = math.min(run.Magnitude + Config.EntryBoost, Config.MaxSpeed),
		began = now,
		spent = 0,
		grade = 0,
		grounded = now,

		finished = false,
		onEnd = onEnd,
	}

	local existing = controller.PhysicsService.GetImpulse(root)
	if existing then
		existing:Destroy()
	end

	Motion.Begin(state)
	scope(controller).active = state

	controller.StatusService:SetStatus(character, Config.Status, true, nil, Config.Source)
	controller.StatusService:SetStatus(character, "NoRotate", true, nil, Config.Source)

	state.velocity.VectorVelocity = state.direction * state.speed
	state.velocity.Parent = root

	Feel.Start(state)
	dust(state, true)

	state.trove:Add(RunService.RenderStepped:Connect(function(dt)
		step(state, dt)
	end))

	state.trove:Add(humanoid:GetPropertyChangedSignal("Jump"):Connect(function()
		if humanoid.Jump then
			finish(state, "Jump", true)
		end
	end))

	state.trove:Add(humanoid.Died:Connect(function()
		finish(state, "Gone", false)
	end))

	return true
end

function SlideComponent:Deactivate(controller, fade: number?)
	local state = scope(controller).active
	if not state then return end

	finish(state, "Release", false, fade)
end

return SlideComponent
