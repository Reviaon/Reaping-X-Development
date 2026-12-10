local TweenService = game:GetService("TweenService")

local Jloader = require("@game/ReplicatedStorage/JLoader")

local Config = require("./Config")
local Types = require("./Types")

type State = Types.State
type Clip = Types.Clip

local Feel = {}

local function load(state: State, clip: Clip, looped: boolean): AnimationTrack
	local track = state.controller.AnimatorService:GetTrack(state.character, clip.Track)
	track.Priority = clip.Priority
	track.Looped = looped

	return track
end

local function holdFov(fov: number?)
	local camera = Jloader.GetHandler("CameraHandler")
	if not camera or typeof(camera.HoldFov) ~= "function" then return end

	camera:HoldFov(Config.Source, fov)
end

local function dropCamera(state: State, offset: number, time: number)
	local info = TweenInfo.new(time, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

	if state.cameraTween then
		state.cameraTween:Cancel()
	end

	state.cameraTween = TweenService:Create(state.humanoid, info, { CameraOffset = Vector3.new(0, offset, 0) })
	state.cameraTween:Play()
end

function Feel.HeldLoop(controller, character: Model): string?
	local weapon = character:GetAttribute(Config.Held.Attribute)
	if typeof(weapon) ~= "string" then return nil end

	local name = weapon .. Config.Held.Suffix

	return if controller.AnimatorService:HasAnimation(name) then name else nil
end

local function loopClip(state: State): Clip
	local held = Feel.HeldLoop(state.controller, state.character)
	if not held then return Config.Loop end

	local clip = table.clone(Config.Loop)
	clip.Track = held

	return clip
end

function Feel.Start(state: State)
	local windup = load(state, Config.Windup, false)

	state.loop = load(state, loopClip(state), true)
	state.windup = windup

	windup:Play(Config.Windup.Fade, 1, Config.Windup.Speed)
	holdFov(Config.Fov)
	dropCamera(state, Config.CameraDrop, Config.CameraDropTime)
end

function Feel.Step(state: State)
	local windup = state.windup
	if not windup then return end

	local clip = Config.Loop
	local length = windup.Length / Config.Windup.Speed
	local elapsed = os.clock() - state.began

	if windup.IsPlaying and (length <= 0 or elapsed < length - clip.Fade) then return end

	state.windup = nil

	if state.loop then
		state.loop:Play(clip.Fade, 1, clip.Speed)
	end

	windup:Stop(clip.Fade)
end

function Feel.Stop(state: State, fade: number)
	if state.windup then
		state.windup:Stop(fade)
		state.windup = nil
	end

	if state.loop then
		state.loop:Stop(fade)
		state.loop = nil
	end

	holdFov(nil)
	dropCamera(state, 0, fade)
end

return Feel
