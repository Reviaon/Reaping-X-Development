--[[@
	**ClimbHandler**: hanging from ledges and climbing between holds, found on whatever rock or wall is there
	- **`Graph`:** rays read the face near the body. `Surface` says which parts can be held, `Scan` finds the lips on them, `Nodes` keeps the holds and what each can reach, `Corners` is the way round a corner
	- **`Room`:** whether a body fits on a hold, along a move and on top. Every way is checked at the size of the body before it is offered, and rock doesn't push a climber, so nothing snags or throws one
	- **`Motion`:** `Grab` takes a ledge out of the air and lets go; `Catch` is what a fall does to the arms that took it; `Vault` goes up and over, from a hang or without one, and `Auto` does so unasked; `WallRun` runs up a tall face and hands over to a leap, a hang or the vault; `Body` holds the root; `Moves` shimmies and reaches; `Leaps` goes for what a hand can't reach
	- **`Visuals`:** `Clips` plays, `Pose` puts the hands on the holds and tips the body, for this player only
	- **`Paths`:** where the body goes in each clip that travels, by name
	- **Caught out of a fall:** a jump that comes up short takes the edge, up to `Catch.Fallen` studs down, and with no key held too once it is a real fall. The hands go out for it, the arms take the weight, and from `Weight.Torn` studs one hand is torn off and has to find the edge again
	- **Keys:** toward a ledge in the air takes it; the movement keys climb; Space pulls up, or with a way held leaps there; C lets go, and so does down with no hold below
	- **Vaults by itself:** running at a low wall, leaning on one for a moment, or holding up at the top of a climb. Over a long drop, or at once, with Space
	- **Runs up a wall:** Space at a tall wall, walked or run up to, or a leap into one. It goes as high either way. Keep the key held to go on over the top, let go to hang
	- **On foot** it costs one ray a step with a key held. Faces are read only in the air or on one
	- Ported from Untitled Forest Game and cut down for survival: no carried speed, no leap longer than its clip, no catching a long fall, and any hurt tears the hands off
]]
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Jloader = require("@game/ReplicatedStorage/JLoader")
local ClimbHandler = Jloader.CreateHandler({ Name = script.Name })

local Types = require("@self/Types")

type Node = Types.Node

local POSE_STEP = "ClimbPose"
local PLATFORM = Enum.HumanoidStateType.PlatformStanding

ClimbHandler.Settings = require("@self/Config")

require("@self/Graph/Surface")(ClimbHandler)
require("@self/Graph/Room")(ClimbHandler)
require("@self/Graph/Scan")(ClimbHandler)
require("@self/Graph/Nodes")(ClimbHandler)
require("@self/Graph/Corners")(ClimbHandler)
require("@self/Motion/Body")(ClimbHandler)
require("@self/Motion/Moves")(ClimbHandler)
require("@self/Motion/Leaps")(ClimbHandler)
require("@self/Motion/Grab")(ClimbHandler)
require("@self/Motion/Catch")(ClimbHandler)
require("@self/Motion/Vault")(ClimbHandler)
require("@self/Motion/WallRun")(ClimbHandler)
require("@self/Motion/Auto")(ClimbHandler)
require("@self/Visuals/Clips")(ClimbHandler)
require("@self/Visuals/Pose")(ClimbHandler)

local controls: any = nil

function ClimbHandler:Clean()
	self:Stop(true)
	self:_unbrace(0)
	self:_dropPose()

	pcall(RunService.UnbindFromRenderStep, RunService, POSE_STEP)

	if self.Trove then
		self.Trove:Destroy()
		self.Trove = nil
	end

	self:_resetGraph()
	self.Pose = nil
	self.Rays = nil
	self.Character = nil
	self.NoCatchUntil = nil
	self.LeapReady = nil
	self.OnLadder = nil
	self.Spent = nil
	self.LadderAt = nil
	self.LookedAt = nil
	self.RanUp = nil
	self.Rush = nil
	self.Floor = nil
	self.TouchedAt = nil
	self.Pressed = nil
	self.Down = nil
	self.Released = nil
end

function ClimbHandler:InitCharacter(controller)
	local character = controller.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not character or not humanoid or not root then return end

	self:Clean()

	self.Controller = controller
	self.Character = character
	self.Humanoid = humanoid
	self.Root = root
	self.Trove = controller.Trove.new()

	self:_initPose()

	RunService:BindToRenderStep(POSE_STEP, Enum.RenderPriority.Last.Value + 1, function(deltaTime: number)
		self:_stepPose(deltaTime)
	end)

	self.Trove:Connect(humanoid.Died, function()
		self:Stop(true)
	end)

	self.Trove:Connect(RunService.Heartbeat, function(deltaTime: number)
		self:_sense(deltaTime)
	end)

	self.Trove:Connect(UserInputService.JumpRequest, function()
		self:_vault()
	end)

	self.Trove:Connect(UserInputService.InputBegan, function(input: InputObject, processed: boolean)
		if processed or not self.Active or self.State == "PullUp" then return end

		if table.find(self.Settings.LetGo, input.KeyCode) then
			self:LetGo()
		elseif table.find(self.Settings.Leap, input.KeyCode) then
			self.LeapAt = os.clock()
			self.LeapWay = self:_input()
		end
	end)
end

function ClimbHandler:IsActive(): boolean
	return self.Active == true
end

function ClimbHandler:GetState(): Types.State?
	return if self.Active then self.State else nil
end

--@ The keys as pushed, whichever way the camera looks: on a wall, forward is up
function ClimbHandler:_input(): Vector2
	if not controls then
		local scripts = self.Controller.Player:FindFirstChildOfClass("PlayerScripts")
		local module = scripts and scripts:FindFirstChild("PlayerModule")
		if not module then return Vector2.zero end

		controls = (require(module) :: any):GetControls()
	end

	local pushed: Vector3 = controls:GetMoveVector()

	local function snap(value: number): number
		return if math.abs(value) > 0.38 then math.sign(value) else 0
	end

	return if pushed.Magnitude > 0.2 then Vector2.new(snap(pushed.X), snap(-pushed.Z)) else Vector2.zero
end

--@ A roll only due, by a body still in the air, leaves the hands free: `IsLandRolling` is held from then on, so it can't be told by that
function ClimbHandler:_allowed(): boolean
	local humanoid: Humanoid = self.Humanoid
	local rolls = Jloader.GetHandler("RollHandler")

	return humanoid.Health > 0
		and not (rolls and rolls:IsRolling())
		and not humanoid.Sit
		and not self.Root.Anchored
		and not self.Controller.StatusService:CheckStatuses(self.Character, self.Settings.Refused)
end

--@ A jump is still said to be on the floor for its first two studs or so
function ClimbHandler:_leaving(): boolean
	return self.Humanoid:GetState() == Enum.HumanoidStateType.Jumping or self.Root.AssemblyLinearVelocity.Y > self.Settings.WallRun.From.Leaving
end

function ClimbHandler:_sense(deltaTime: number)
	if not self.Character.Parent or self.Humanoid.Health <= 0 then
		self:Stop(true)
		return
	end

	if self.Spent and not self:_leaping() then
		self:_spend(false)
	end

	if not self.Active then
		if self.Humanoid.FloorMaterial ~= Enum.Material.Air then
			if not self:_leaving() then
				self.Floor = self.Root.Position.Y
			end

			self.Released = nil
			self.RanUp = false
		end

		self:_ladder()
		self:_ahead(deltaTime)
		self:_watch(deltaTime)

		if self.Bracing and os.clock() > self.BracedUntil then
			self:_unbrace()
		end

		return
	end

	if self.Dropping then
		self:_drop()
		return
	end

	local health = self.Humanoid.Health
	local hurt = health < self.Health - 0.01
	self.Health = health

	if hurt or self.Controller.StatusService:CheckStatuses(self.Character, self.Settings.Broken) then
		self:_fall()
		return
	end

	if self.State == "PullUp" then
		self:_stepPullUp()
		return
	end

	self:_seedHeld()
	self:_drain()

	if self.State == "Run" then
		self:_stepRun(deltaTime)
	elseif self.State == "Catch" then
		self:_stepCatch(deltaTime)
	elseif self.State == "Dyno" then
		self:_stepDyno()
	else
		self:_stepHang(deltaTime)
	end
end

--@ The body is the climb's from here until `Stop`
function ClimbHandler:_mount()
	local character: Model, humanoid: Humanoid = self.Character, self.Humanoid
	local statuses = self.Controller.StatusService

	self.Active = true
	self.Dropping = false
	self.Eased = false
	self.Sinking = 0
	self.Health = humanoid.Health
	self.Lost = nil
	self.LeapAt = nil
	self.Down = nil
	self.Came = self.Root.AssemblyLinearVelocity
	self.Arrived = nil
	self.Climb = self.Controller.Trove.new()

	statuses:SetStatus(character, self.Settings.Status, true)
	statuses:SetStatus(character, self.Settings.RotateStatus, true, nil, script.Name)

	humanoid:SetStateEnabled(PLATFORM, true)
	humanoid.PlatformStand = true
	humanoid.Jump = false

	self:_restArms()
	self:_build()
end

--@ `over` goes straight up onto it, without hanging first. `speed` is the studs/s of a fall the arms have to stop
function ClimbHandler:Start(node: Node, over: boolean?, speed: number?)
	if self.Active then return end

	local velocity = self.Root.AssemblyLinearVelocity

	self:_mount()

	if over and self:_beginPullUp(node) then
		self:_unbrace()
		return
	end

	if speed then
		self:_catch(node, velocity, speed)
	else
		self:_attach(node, velocity)
	end

	self:_give(velocity.Magnitude)
end

function ClimbHandler:Stop(immediate: boolean?, into: Enum.HumanoidStateType?)
	if not self.Active then return end

	local character: Model, humanoid: Humanoid = self.Character, self.Humanoid
	local statuses = self.Controller.StatusService

	self.Active = false
	self.State = nil
	self.Node = nil
	self.Move = nil
	self.Flight = nil
	self.PullUp = nil
	self.Run = nil
	self.LastLead = nil
	self.Catch = nil
	self.Seeded = nil

	self:_stopTracks(immediate)
	self.Climb:Destroy()
	self.Climb = nil

	if character.Parent then
		self:_unghost()
		statuses:RemoveStatus(character, self.Settings.Status)
		statuses:RemoveStatus(character, self.Settings.RotateStatus, script.Name)
	end

	if humanoid.Parent then
		humanoid.PlatformStand = false
		humanoid:SetStateEnabled(PLATFORM, false)

		if humanoid.Health > 0 and humanoid:GetState() == PLATFORM then
			humanoid:ChangeState(into or Enum.HumanoidStateType.Freefall)
		end
	end
end

function ClimbHandler:_setState(state: Types.State)
	self.State = state
end

return ClimbHandler
