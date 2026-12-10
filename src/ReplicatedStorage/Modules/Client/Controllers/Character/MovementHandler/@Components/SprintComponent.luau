local SprintComponent = {}

local RunService = game:GetService("RunService")

local Jloader = require("@game/ReplicatedStorage/JLoader")

local SCOPE = "Sprint"
local SPRINT_FOV = -15 --@ Degrees added to the camera's field of view while sprinting, eased by `CameraHandler:HoldFov`
local YIELD_TO = { IsBlocking = true, IsAiming = true }
local SUPPRESSED_BY = { ComboLocked = true, IsStunned = true, IsSwimming = true }
local REFUSED_BY = { IsSprinting = true, IsBlocking = true, IsAiming = true, IsCrouching = true }
local START_FADE = 0.1
local STOP_FADE = 0.3

local function holdFov(held: boolean)
	local camera = Jloader.GetHandler("CameraHandler")
	if not camera or typeof(camera.HoldFov) ~= "function" then return end

	camera:HoldFov(SCOPE, if held then SPRINT_FOV else nil)
end

local function stopSprint(controller, fade: number?)
	local state = controller:Scope(SCOPE)

	if state.track then
		state.track:Stop(fade or STOP_FADE)
		state.track = nil
		controller.SprintTrack = nil
	end
end

function SprintComponent:CanActivate(controller, _combatState): boolean
	local Character = controller.Character
	if not Character then return false end

	if controller.StatusService:IsHitYielded(Character) then
		return false
	end

	return true
end

function SprintComponent:Init(controller)
	if not controller.Character then return end
	SprintComponent.Reset(controller)
end

function SprintComponent:Activate(controller, fade: number?)
	local Character = controller.Character
	if not Character then return end

	local Humanoid = Character:FindFirstChild("Humanoid")
	if not Humanoid then return end

	if Humanoid.MoveDirection.Magnitude <= 0 then return end

	if controller.StatusService:CheckStatuses(Character, REFUSED_BY) then return end
	if controller.StatusService:IsHitYielded(Character) or controller.StatusService:IsActionLocked(Character) then return end

	controller.StatusService:SetStatus(Character, "IsSprinting", true)

	local state = controller:Scope(SCOPE)

	state.track = controller.AnimatorService:GetTrack(Character, "UniversalSprintAnim")
	state.track.Priority = Enum.AnimationPriority.Action

	if not controller.StatusService:CheckStatuses(Character, SUPPRESSED_BY) then
		state.track:Play(fade or START_FADE)
		state.track:AdjustSpeed(1.25)
	end

	state.trove = controller.Trove.new()

	holdFov(true)

	state.trove:Add(RunService.Heartbeat:Connect(function()
		if controller.StatusService:CheckStatuses(Character, YIELD_TO) then
			SprintComponent:Deactivate(controller)
		end

		if not controller.StatusService:CheckStatuses(Character, { IsSprinting = true }) then
			if state.trove then
				state.trove:Clean()
				state.trove = nil
			end
			return
		end

		if Humanoid.MoveDirection.Magnitude <= 0 or controller.StatusService:CheckStatuses(Character, SUPPRESSED_BY) then
			if state.track and state.track.IsPlaying then
				state.track:Stop(STOP_FADE)
			end
		else
			if state.track and not state.track.IsPlaying
				and not (Humanoid.FloorMaterial == Enum.Material.Air
				or Humanoid:GetState() == Enum.HumanoidStateType.Jumping) then
				state.track:Play()
			end
		end
	end))

	controller.SprintTrack = state.track
end

function SprintComponent:Deactivate(controller, fade: number?)
	local Character = controller.Character
	if not Character then return end

	if controller.StatusService:CheckStatuses(Character, { IsSprinting = true }) then
		controller.StatusService:RemoveStatus(Character, "IsSprinting")
	end

	holdFov(false)
	stopSprint(controller, fade)
end

function SprintComponent.Reset(controller)
	if not controller then return end

	holdFov(false)
	stopSprint(controller)

	local state = controller:Scope(SCOPE)

	if state.trove then
		state.trove:Clean()
		state.trove = nil
	end
end

return SprintComponent
