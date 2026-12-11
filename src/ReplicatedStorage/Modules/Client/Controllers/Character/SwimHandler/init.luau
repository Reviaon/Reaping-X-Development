local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Jloader = require(ReplicatedStorage:WaitForChild("JLoader"))
local SwimHandler = Jloader.CreateHandler({ Name = script.Name })

local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local GlobalFunctions = Jloader.GlobalFunctions
local Water = GlobalFunctions.Water
local Trove = GlobalFunctions.Trove

local Types = require("@self/Types")

local LEAN_STEP = "SwimLean"
local PLATFORM = Enum.HumanoidStateType.PlatformStanding

SwimHandler.Settings = require("@self/Config") :: Types.Config

require("@self/Motion/Body")(SwimHandler)
require("@self/Motion/Steer")(SwimHandler)
require("@self/Motion/Arc")(SwimHandler)
require("@self/Motion/Dive")(SwimHandler)
require("@self/Motion/Leap")(SwimHandler)
require("@self/Visuals/Lean")(SwimHandler)
require("@self/Visuals/Animating")(SwimHandler)
require("@self/Visuals/Effects")(SwimHandler)
require("@self/Visuals/Tread")(SwimHandler)

local function statuses()
	return GlobalFunctions.StatusService
end

function SwimHandler:Init()
	if self.Ready then return end

	self.Ready = true
	self.Active = false
	self.Mode = nil
	self:_fetchEffect()
end

function SwimHandler:Clean()
	self:Stop(true)
	self:_dropPrelude()
	self:_land(0)

	pcall(RunService.UnbindFromRenderStep, RunService, LEAN_STEP)
	self:_dropLean()
	self.RootJoint = nil
	self.JointLooked = nil
	self.Loaded = nil
	self.GroundParams = nil

	if self.Trove then
		self.Trove:Destroy()
		self.Trove = nil
	end

	self.Character = nil
	self.Humanoid = nil
	self.Root = nil
end

function SwimHandler:InitCharacter(controller)
	local character = controller.Character
	local humanoid = controller.Humanoid or (character and character:FindFirstChildOfClass("Humanoid"))
	local root = controller.HumanoidRootPart or (character and character:FindFirstChild("HumanoidRootPart"))
	if not character or not humanoid or not root then return end

	self:Init()
	self:Clean()

	self.Trove = Trove.new()
	self.Character = character
	self.Humanoid = humanoid
	self.Root = root
	self.BodyOn = nil
	self.RootJoint = self:_findRootJoint()

	RunService:BindToRenderStep(LEAN_STEP, Enum.RenderPriority.Last.Value + 1, function(deltaTime)
		self:_stepLean(deltaTime)
	end)

	self.Trove:Connect(humanoid.Died, function()
		self:Stop(true)
	end)

	local idle = math.huge

	self.Trove:Connect(RunService.Heartbeat, function(deltaTime)
		local settings = self.Settings
		local body = self.Root

		if not self.Active and body and body.AssemblyLinearVelocity.Y > -settings.IdleFall then
			idle += deltaTime
			if idle < 1 / math.max(settings.IdleRate, 1) then return end
		end

		idle = 0
		self:_sense(deltaTime)
	end)

	self.Trove:Connect(UserInputService.InputBegan, function(input, processed)
		if processed or not self.Active then return end

		local key = input.KeyCode

		if key == self.Settings.DiveKey then
			self.DiveRequested = true
		end

		if key == self.Settings.BoostKey then
			self.BoostRequested = true
		end

		if key == self.Settings.LeapKey then
			self.LeapRequested = true
		end
	end)
end

function SwimHandler:IsActive(): boolean
	return self.Active == true
end

function SwimHandler:GetMode(): Types.Mode?
	return if self.Active then self.Mode else nil
end

function SwimHandler:_refused(): boolean
	return statuses():CheckStatuses(self.Character, self.Settings.RefusedBy)
end

function SwimHandler:_sense(deltaTime: number)
	local settings = self.Settings
	local character, humanoid, root = self.Character, self.Humanoid, self.Root

	if not character or not character.Parent or not humanoid or humanoid.Health <= 0 then
		if self.Active then
			self:Stop(true)
		end
		return
	end

	local surface, _, depth = Water.At(root.Position, settings.Slack)

	if not self.Active then
		self:_touch()

		if self:_refused() or self:_leaping() then
			self:_dropPrelude()
		elseif depth and depth >= settings.EnterDepth and not humanoid.Sit
			and not self:_wadeable(depth, settings.StandColumn + settings.StandMargin)
		then
			self:Start(surface, depth)
		else
			self:_preDive()
		end

		return
	end

	if not depth or self:_refused() then
		self:Stop()
		return
	end

	if (depth < settings.ExitDepth and self:_grounded()) or self:_wadeable(depth, settings.StandColumn) then
		local now = os.clock()
		self.Shallow = self.Shallow or now

		if now - self.Shallow >= settings.ExitGrace then
			self:Stop()
			return
		end
	else
		self.Shallow = nil
	end

	self:_update(deltaTime, surface, depth)
end

function SwimHandler:_ensureParams(): RaycastParams?
	if self.GroundParams then
		return self.GroundParams
	end

	local character = self.Character
	if not character then return nil end

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character }
	params.IgnoreWater = true
	params.RespectCanCollide = true

	self.GroundParams = params

	return params
end

function SwimHandler:_wadeable(depth: number?, column: number): boolean
	local root = self.Root
	if not root or not depth then return false end

	local hit = workspace:Raycast(root.Position, Vector3.new(0, -self.Settings.StandReach, 0), self:_ensureParams())

	return hit ~= nil and depth + hit.Distance < column
end

function SwimHandler:_grounded(): boolean
	local params = self.GroundParams
	if not params then return false end

	return workspace:Raycast(self.Root.Position, Vector3.new(0, -self.Settings.GroundReach, 0), params) ~= nil
end

function SwimHandler:Start(surface: number, depth: number): boolean
	if self.Active then return false end

	local settings = self.Settings
	local character, humanoid, root = self.Character, self.Humanoid, self.Root

	if not character or not character.Parent or not humanoid or humanoid.Health <= 0 then
		return false
	end

	local flight = self.Flight
	local plunge = self:_plungeSpeed()

	self.Active = true
	self.Sinking = nil
	self.Dolphin = nil
	self.Shallow = nil
	self.DiveRequested = false
	self.BoostRequested = false
	self.LeapRequested = false
	self.LeapUntil = nil
	self.BoostFrom = nil
	self.BoostReady = nil
	self.Held = nil
	self.HeldUntil = nil
	self.HeldMoving = nil
	self.Swim = Trove.new()

	statuses():SetStatus(character, settings.Status, true)
	statuses():SetStatus(character, settings.RotateStatus, true)

	humanoid:SetStateEnabled(PLATFORM, true)
	humanoid.PlatformStand = true
	humanoid.Jump = false

	self.GroundParams = nil
	self:_ensureParams()

	local arriving = root.AssemblyLinearVelocity
	local carried = Vector3.new(arriving.X, math.max(arriving.Y, -settings.PlungeMax), arriving.Z)

	self:_build(carried)
	self:_loadTracks()

	local touched = self:_splashedLately()
	local entry = if touched and self.SplashPoint then self.SplashPoint else Vector3.new(root.Position.X, surface, root.Position.Z)

	if arriving.Y < -settings.SplashSpeed and not touched then
		self.SplashedAt = os.clock()
		self.SplashPoint = entry
		self:_splash(entry, -arriving.Y)
	end

	local prelude = self.Prelude
	self.Prelude = nil

	if flight and not self:CanDive() then
		self:_land()
		flight = nil
	end

	if flight then
		self:_setMode("Diving")
		self:_dolphin(flight)
	elseif prelude and os.clock() < prelude.Until then
		self:_setMode("Diving")
		self:_adopt(prelude)
	elseif arriving.Y < -plunge and self:CanDive() then
		self:_setMode("Diving")
		self:_plunge()
	else
		self:_setMode("Surface")
	end

	if self.Mode == "Diving" then
		self:_diveSplash(entry, -arriving.Y)
	end

	self:_update(0, surface, depth)

	return true
end

function SwimHandler:Stop(immediate: boolean?): boolean
	if not self.Active then return false end

	local settings = self.Settings
	local character, humanoid = self.Character, self.Humanoid

	self.Active = false
	self.Mode = nil
	self.Dolphin = nil
	self.Shallow = nil
	self.PlungeUntil = nil
	self.Sinking = nil
	self.Held = nil
	self.HeldUntil = nil
	self.HeldMoving = nil
	self.BoostRequested = false
	self.BoostFrom = nil
	self.BoostReady = nil
	self.LeanWanted = nil
	self.LeanHeading = nil

	self:_closeLens()
	self:_stopTracks(immediate)
	self:_strip(immediate)
	self:_body(false)

	if immediate then
		self:_dropLean()
	end

	if self.Swim then
		self.Swim:Destroy()
		self.Swim = nil
	end

	if character and character.Parent then
		character:SetAttribute(settings.ModeAttribute, nil)
		statuses():RemoveStatus(character, settings.Status)
		statuses():RemoveStatus(character, settings.RotateStatus)
	end

	if humanoid and humanoid.Parent then
		humanoid.PlatformStand = false
		humanoid:SetStateEnabled(PLATFORM, false)

		if humanoid:GetState() == PLATFORM then
			humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
		end
	end

	return true
end

function SwimHandler:_setMode(mode: Types.Mode)
	if self.Mode == mode then return end

	self.Mode = mode

	local character = self.Character

	if character and character.Parent then
		character:SetAttribute(self.Settings.ModeAttribute, mode)
	end

	self:_applyMode(mode)
	self:_restroke(mode)

	if mode ~= "Surface" then
		self:_effect(false)
	end

	self:_body(mode == "Diving")
end

return SwimHandler
