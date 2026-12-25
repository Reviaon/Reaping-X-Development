local RunService = game:GetService("RunService")

local Jloader = require("@game/ReplicatedStorage/JLoader")
local RollHandler = Jloader.CreateHandler({ Name = script.Name })

local Config = require("@self/Config")
local Types = require("@self/Types")

require("@self/Motion")(RollHandler)

local GROUNDED = {
	[Enum.HumanoidStateType.Landed] = true,
	[Enum.HumanoidStateType.Running] = true,
	[Enum.HumanoidStateType.RunningNoPhysics] = true,
}

local AIRBORNE = {
	[Enum.HumanoidStateType.Jumping] = true,
	[Enum.HumanoidStateType.Freefall] = true,
}

local function statuses()
	return Jloader.GlobalFunctions.StatusService
end

function RollHandler:Clean()
	self:_unroll()
	pcall(RunService.UnbindFromRenderStep, RunService, Config.StepName)

	if self.Watch then
		self.Watch:Disconnect()
		self.Watch = nil
	end

	self.Character = nil
	self.Humanoid = nil
	self.Root = nil
end

function RollHandler:InitCharacter(controller)
	local character = controller.Character
	local humanoid = controller.Humanoid or (character and character:FindFirstChildOfClass("Humanoid"))
	local root = controller.HumanoidRootPart or (character and character:FindFirstChild("HumanoidRootPart"))
	if not character or not humanoid or not root then return end

	self:Clean()

	self.Character = character
	self.Humanoid = humanoid
	self.Root = root

	self.Watch = humanoid.StateChanged:Connect(function(_, new)
		if new == Enum.HumanoidStateType.Jumping then
			self:_left(Config.Catch.Jumped)
		elseif new == Enum.HumanoidStateType.Freefall then
			self:_left(Config.Catch.Ran)
		end
	end)

	RunService:BindToRenderStep(Config.StepName, Enum.RenderPriority.Last.Value + 2, function()
		self:_step()
	end)
end

function RollHandler:Arm(heading: Vector3)
	local character, root = self.Character, self.Root
	if not character or not root then return end

	self:_unroll()

	self.Touchdown = {
		Began = os.clock(),
		Heading = Vector3.new(heading.X, 0, heading.Z),
		Forced = true,
		Apex = root.Position.Y,
		Due = false,
	} :: Types.Touchdown

	self:_due(self.Touchdown)
	statuses():SetStatus(character, Config.RotateStatus, true, Config.ArmTime, Config.FacingSource)
end

function RollHandler:Cancel()
	self:_unroll()
end

function RollHandler:IsRolling(): boolean
	return self.Rolling ~= nil
end

function RollHandler:_left(status: string)
	local character, root = self.Character, self.Root
	if not character or not root or self.Rolling or self.Touchdown then return end

	task.defer(function()
		if self.Touchdown or self.Rolling or character:GetAttribute(status) == nil then return end

		self.Touchdown = {
			Began = os.clock(),
			Heading = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z),
			Forced = false,
			Apex = root.Position.Y,
			Due = false,
		} :: Types.Touchdown
	end)
end

function RollHandler:_step()
	local rolling: Types.Rolling? = self.Rolling

	if rolling then
		self:_rolling(rolling)
		return
	end

	local touchdown: Types.Touchdown? = self.Touchdown
	local humanoid, root = self.Humanoid, self.Root
	if not touchdown or not humanoid or not root then return end

	local now = os.clock()
	local elapsed = now - touchdown.Began
	local limit = if touchdown.Forced then Config.ArmTime else Config.Catch.MaxWatch

	touchdown.Apex = math.max(touchdown.Apex, root.Position.Y)

	local fallen = touchdown.Apex - root.Position.Y

	if humanoid.Health <= 0 or elapsed > limit or fallen >= Config.Catch.Most or self:_refused() then
		self:_unroll()
		return
	end

	if not touchdown.Due and (fallen >= Config.Catch.Height or elapsed >= Config.Catch.Airtime) then
		self:_due(touchdown)
	end

	local state = humanoid:GetState()

	if elapsed >= Config.MinAirtime and GROUNDED[state] then
		if touchdown.Due then
			self:_roll(touchdown)
		else
			self:_unroll()
		end
		return
	end

	if not AIRBORNE[state] and elapsed >= Config.MinAirtime then
		self:_unroll()
		return
	end

	if touchdown.Forced then
		touchdown.Heading = self:_course(touchdown.Heading)
		self:_holdFacing(touchdown.Heading)
	else
		touchdown.Heading = self:_course(touchdown.Heading)
	end
end

return RollHandler
