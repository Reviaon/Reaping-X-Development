--[[@
	**JumpComponent**: makes a well-timed jump always happen
	- **Early:** a press while jumping isn't allowed yet (the cooldown, a landing, the end of a swing) goes off as soon as it is
	- **Late:** a press just after running off an edge still jumps
	- **Never more jumps:** the power and the cooldown stay with `PropertiesHandler`, and one press is one jump
]]
local UserInputService = game:GetService("UserInputService")

local Config = require("@self/Config")

local JumpComponent = {}

local SCOPE = "Jump"

local RUNNING = {
	[Enum.HumanoidStateType.Running] = true,
	[Enum.HumanoidStateType.RunningNoPhysics] = true,
	[Enum.HumanoidStateType.Landed] = true,
}

local function allowed(controller, humanoid: Humanoid): boolean
	return humanoid.JumpPower > 0
		and humanoid.Health > 0
		and not controller.StatusService:CheckStatuses(controller.Character, Config.Refused)
end

local function release(controller, state, humanoid: Humanoid)
	local pressed = state.pressed
	if not pressed or os.clock() - pressed > Config.Buffer then return end
	if humanoid.FloorMaterial == Enum.Material.Air or not allowed(controller, humanoid) then return end

	state.pressed = nil
	humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
end

local function press(controller, state, humanoid: Humanoid)
	if controller.StatusService:CheckStatuses(controller.Character, Config.Unheard) then return end

	local now = os.clock()
	state.pressed = now

	if not state.leftAt or now - state.leftAt > Config.Ledge or not allowed(controller, humanoid) then return end

	state.leftAt = nil
	state.pressed = nil
	humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
end

function JumpComponent:Init(controller)
	if not controller.Character then return end

	JumpComponent.Reset(controller)

	local state = controller:Scope(SCOPE)
	local humanoid = controller.Humanoid
	local trove = controller.Trove.new()
	state.trove = trove

	trove:Add(UserInputService.JumpRequest:Connect(function()
		press(controller, state, humanoid)
	end))

	trove:Add(humanoid:GetPropertyChangedSignal("JumpPower"):Connect(function()
		release(controller, state, humanoid)
	end))

	trove:Add(humanoid.StateChanged:Connect(function(old, new)
		if new == Enum.HumanoidStateType.Jumping then
			state.leftAt = nil
			state.pressed = nil
		elseif new == Enum.HumanoidStateType.Freefall then
			state.leftAt = if RUNNING[old] then os.clock() else nil
		elseif RUNNING[new] then
			state.leftAt = nil
			release(controller, state, humanoid)
		end
	end))

	trove:Add(humanoid.Died:Connect(function()
		JumpComponent.Reset(controller)
	end))
end

function JumpComponent.Reset(controller)
	if not controller then return end

	local state = controller:Scope(SCOPE)
	state.pressed = nil
	state.leftAt = nil

	if state.trove then
		state.trove:Clean()
		state.trove = nil
	end
end

return JumpComponent
