--[[@
	**StrafeComponent**: the walk and the crouched walk, in the direction the body is going
	- **One clip at a time**, picked from the set in `Config.Sets` by heading; `Gait` keeps it in step with the clip before it
	- **Diagonals** turn the body to the heading: the wanted turn is left in `Turn` for `LeanComponent`, which owns the root joint
	- **The sprint** has its own clip (`SprintComponent`); the walk stops while that plays, and with the keys let go nothing walks through the braking
]]
local RunService = game:GetService("RunService")

local Config = require("@self/Config")
local Types = require("@self/Types")
local PaceComponent = require("./PaceComponent")
local Gait = require("../Gait")
local GaitTypes = require("../Gait/Types")

type State = Types.State

local StrafeComponent = {}

local SCOPE = "Strafe"

local function clipsOf(controller): GaitTypes.Set
	for _, set in Config.Sets do
		if not set.Status or controller.StatusService:CheckStatuses(controller.Character, { [set.Status] = true }) then
			return set.Clips
		end
	end

	return Config.Sets[#Config.Sets].Clips
end

local function stop(state: State)
	if state.track then
		state.track:Stop(Config.Stop)
	end

	state.track = nil
	state.clip = nil
	state.direction = nil
	state.turn = 0
end

local function update(controller, state: State)
	local humanoid, root = controller.Humanoid, controller.HumanoidRootPart
	if not humanoid or not root then return end

	local statuses = controller.StatusService
	local sprint = controller.SprintTrack
	local heading = humanoid.MoveDirection

	if Config.Lifted[humanoid:GetState()] or heading.Magnitude <= 0 or PaceComponent.Wish(controller) == Vector3.zero or (sprint and sprint.IsPlaying) or statuses:CheckStatuses(controller.Character, Config.Off) then
		stop(state)
		return
	end

	local angle = Gait.Angle(root.CFrame:VectorToObjectSpace(heading))
	local direction = Gait.Direction(angle, state.direction)
	local clip = clipsOf(controller)[direction]

	if state.clip ~= clip or not state.track or not state.track.IsPlaying then
		if state.track then
			state.track:Stop(Config.Fade)
		end

		state.track = Gait.Play(controller, clip, Enum.AnimationPriority.Movement, Config.Fade)
		state.clip = clip
	else
		Gait.Follow(controller, clip, state.track)
	end

	state.direction = direction

	state.turn = if statuses:CheckStatuses(controller.Character, Config.Square) then 0 else Gait.Body(Gait.Turn(angle, direction))
end

function StrafeComponent.Turn(controller): number
	return controller:Scope(SCOPE).turn or 0
end

function StrafeComponent:Init(controller)
	if not controller.Character then return end

	StrafeComponent.Reset(controller)

	local state: State = controller:Scope(SCOPE)
	state.trove = controller.Trove.new()
	state.turn = 0

	state.trove:Add(RunService.RenderStepped:Connect(function()
		update(controller, state)
	end))

	state.trove:Add(controller.Humanoid.Died:Connect(function()
		StrafeComponent.Reset(controller)
	end))
end

function StrafeComponent.Reset(controller)
	if not controller then return end

	local state: State = controller:Scope(SCOPE)
	stop(state)

	if state.trove then
		state.trove:Clean()
		state.trove = nil
	end
end

return StrafeComponent
