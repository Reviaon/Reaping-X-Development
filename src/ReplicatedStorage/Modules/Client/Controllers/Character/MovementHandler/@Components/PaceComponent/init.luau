--[[@
	**PaceComponent**: gives the walk, sprint and crouch weight
	- **What:** the humanoid jumps to full speed, stops and turns back within a frame or two. This eases the speed it is asked for, so the body builds up, brakes and carries through a turn
	- **Owner:** it alone writes `WalkSpeed` on this client; `PropertiesHandler` leaves the wanted speed in `Config.Goal`
	- **Stands aside** while an impulse, a knockback or a `Yield` status moves the body, and picks up from the speed the body is left with
	- **`Snap` statuses** (attacks, blocks, stuns) take their speed at once
]]
local Jloader = require("@game/ReplicatedStorage/JLoader")

local Config = require("@self/Config")
local Shape = require("@self/Shape")
local Types = require("@self/Types")

local PaceComponent = {}

local SCOPE = "Pace"
local FLAT = Vector3.new(1, 0, 1)

local controls: any = nil

local function tilt(): number
	if not controls then
		local player = Jloader.GlobalFunctions.ClientController.Player
		local scripts = player and player:FindFirstChildOfClass("PlayerScripts")
		local module = scripts and scripts:FindFirstChild("PlayerModule")
		local ok, found = pcall(function()
			return (require(module) :: any):GetControls()
		end)

		controls = if ok and found then found else { GetMoveVector = function() return Vector3.zero end }
	end

	local pushed = controls:GetMoveVector().Magnitude

	return if pushed > 0.05 then math.min(pushed, 1) else 1
end

local function yields(controller, root: BasePart, humanoid: Humanoid): boolean
	if root.Anchored or humanoid.Sit or humanoid.Health <= 0 then return true end

	local impulse = controller.PhysicsService.GetImpulse(root)
	if impulse and impulse.Enabled then return true end

	return controller.KnockbackService.Active(controller.Character) ~= nil
		or controller.StatusService:CheckStatuses(controller.Character, Config.Yield)
end

local function checkBlocked(state: Types.State, velocity: Vector3, actual: Vector3, dt: number): Vector3
	local settings = Config.Blocked
	local speed = velocity.Magnitude

	if speed < settings.Least then
		state.blocked = 0
		return velocity
	end

	local along = math.max(actual:Dot(velocity / speed), 0)

	if along >= speed * settings.Share then
		state.blocked = 0
		return velocity
	end

	state.blocked += dt

	return if state.blocked >= settings.After then velocity / speed * math.max(along, settings.Least) else velocity
end

local function step(controller, state: Types.State, dt: number, onMove: () -> ())
	local humanoid, root = controller.Humanoid, controller.HumanoidRootPart
	if not humanoid or not root or not root.Parent then return end

	local goal = controller:Get(Config.Goal) or humanoid.WalkSpeed
	local wish = humanoid.MoveDirection * FLAT
	local moved = state.wish == Vector3.zero and wish ~= Vector3.zero

	state.wish = wish
	controller:Set(Config.Wish, wish)

	if yields(controller, root, humanoid) then
		state.velocity = nil
		humanoid.WalkSpeed = goal

		if moved then onMove() end

		return
	end

	local actual = root.AssemblyLinearVelocity * FLAT
	local velocity = state.velocity

	if not velocity then
		velocity = if actual.Magnitude > goal then (if goal > 0 then actual.Unit * goal else Vector3.zero) else actual
		state.blocked = 0
	else
		velocity = checkBlocked(state, velocity, actual, dt)
	end

	local target = if wish == Vector3.zero then wish else wish * goal * tilt()

	if controller.StatusService:CheckStatuses(controller.Character, Config.Snap) then
		velocity = target
	else
		local rates = if humanoid.FloorMaterial == Enum.Material.Air then Config.Air else Config.Ground
		velocity = Shape.Step(velocity, target, rates, math.min(dt, 1 / 20))
	end

	local speed = velocity.Magnitude
	local top = math.max(goal, speed)

	state.velocity = velocity
	humanoid.WalkSpeed = top
	humanoid:Move(if speed > Config.Still then velocity / top else Vector3.zero, false)

	if moved then onMove() end
end

function PaceComponent.Wish(controller): Vector3
	local wish = controller:Get(Config.Wish)
	if typeof(wish) == "Vector3" then return wish end

	local humanoid = controller.Humanoid

	return if humanoid then humanoid.MoveDirection * FLAT else Vector3.zero
end

function PaceComponent.Speed(controller): number
	local root = controller.HumanoidRootPart

	return if root then (root.AssemblyLinearVelocity * FLAT).Magnitude else 0
end

function PaceComponent:Init(controller, onMove: () -> ())
	if not controller.Character then return end

	PaceComponent.Reset(controller)

	local state: Types.State = controller:Scope(SCOPE)
	state.trove = controller.Trove.new()
	state.wish = Vector3.zero
	state.blocked = 0

	controller:Set("PaceOwned", true)

	state.trove:BindToRenderStep(Config.Step, Enum.RenderPriority.Input.Value + 2, function(dt: number)
		step(controller, state, dt, onMove)
	end)

	state.trove:Add(controller.Humanoid.Died:Connect(function()
		PaceComponent.Reset(controller)
	end))
end

function PaceComponent.Reset(controller)
	if not controller then return end

	controller:Remove("PaceOwned")
	controller:Remove(Config.Wish)

	local state = controller:Scope(SCOPE)
	state.velocity = nil

	if state.trove then
		state.trove:Clean()
		state.trove = nil
	end
end

return PaceComponent
