--[[@
	**SprintComponent**: the sprint's status, clip and narrowed view
	- **Started and stopped** by `Posture`; the speed itself comes from `IsSprinting` in `StatusLibrary`, eased by `PaceComponent`
	- **The clip and the view** follow the run, not the key: standing still with the key held drops both
]]
local RunService = game:GetService("RunService")

local Jloader = require("@game/ReplicatedStorage/JLoader")

local Config = require("@self/Config")
local Gait = require("../Gait")

local SprintComponent = {}

local SCOPE = "Sprint"
local STATUS = { IsSprinting = true }

local function holdFov(state, held: boolean)
	if state.fovHeld == held then return end

	local camera = Jloader.GetHandler("CameraHandler")
	if not camera or typeof(camera.HoldFov) ~= "function" then return end

	state.fovHeld = held
	camera:HoldFov(SCOPE, if held then Config.Fov else nil)
end

local function stopTrack(controller, fade: number?)
	local state = controller:Scope(SCOPE)

	if state.track then
		state.track:Stop(fade or Config.StopFade)
		state.track = nil
		controller:Remove("SprintTrack")
	end
end

local function airborne(humanoid: Humanoid): boolean
	return humanoid.FloorMaterial == Enum.Material.Air or humanoid:GetState() == Enum.HumanoidStateType.Jumping
end

local function run(controller, state, fade: number?)
	state.track = Gait.Play(controller, Config.Clip, Config.Priority, fade or Config.StartFade)
	controller:Set("SprintTrack", state.track)
end

local function step(controller, state, character: Model, humanoid: Humanoid)
	if controller.StatusService:CheckStatuses(character, Config.YieldTo) then
		SprintComponent:Deactivate(controller)
	end

	if not controller.StatusService:CheckStatuses(character, STATUS) then
		if state.trove then
			state.trove:Clean()
			state.trove = nil
		end

		return
	end

	local now = os.clock()
	local moving = humanoid.MoveDirection.Magnitude > 0

	if moving then
		state.movedAt = now
	end

	holdFov(state, moving or now - (state.movedAt or 0) <= Config.FovRest)

	if not moving or controller.StatusService:CheckStatuses(character, Config.SuppressedBy) then
		stopTrack(controller)
	elseif state.track and state.track.IsPlaying then
		Gait.Follow(controller, Config.Clip, state.track)
	elseif not airborne(humanoid) then
		run(controller, state)
	end
end

function SprintComponent:Init(controller)
	if not controller.Character then return end
	SprintComponent.Reset(controller)
end

function SprintComponent:CanActivate(controller, _combatState): boolean
	local character = controller.Character

	return character ~= nil and not controller.StatusService:IsHitYielded(character)
end

function SprintComponent:Activate(controller, fade: number?)
	local character = controller.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not character or not humanoid or humanoid.MoveDirection.Magnitude <= 0 then return end

	local statuses = controller.StatusService

	if statuses:CheckStatuses(character, Config.RefusedBy) then return end
	if statuses:IsHitYielded(character) or statuses:IsActionLocked(character) then return end

	statuses:SetStatus(character, "IsSprinting", true)

	local state = controller:Scope(SCOPE)

	if state.trove then
		state.trove:Clean()
	end

	state.trove = controller.Trove.new()
	state.movedAt = os.clock()

	if not statuses:CheckStatuses(character, Config.SuppressedBy) then
		run(controller, state, fade)
	end

	holdFov(state, true)

	state.trove:Add(RunService.Heartbeat:Connect(function()
		step(controller, state, character, humanoid)
	end))
end

function SprintComponent:Deactivate(controller, fade: number?)
	local character = controller.Character
	if not character then return end

	if controller.StatusService:CheckStatuses(character, STATUS) then
		controller.StatusService:RemoveStatus(character, "IsSprinting")
	end

	holdFov(controller:Scope(SCOPE), false)
	stopTrack(controller, fade)
end

function SprintComponent.Reset(controller)
	if not controller then return end

	local state = controller:Scope(SCOPE)

	state.fovHeld = nil
	holdFov(state, false)
	stopTrack(controller)

	if state.trove then
		state.trove:Clean()
		state.trove = nil
	end
end

return SprintComponent
