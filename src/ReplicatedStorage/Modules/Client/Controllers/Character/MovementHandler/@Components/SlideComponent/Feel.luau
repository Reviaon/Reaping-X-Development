local RunService = game:GetService("RunService")

local Jloader = require("@game/ReplicatedStorage/JLoader")

local Config = require("./Config")
local Types = require("./Types")

type State = Types.State
type Clip = Types.Clip

local Feel = {}

local RUSH = Config.Source .. "Rush"

local rush = 0
local closing: RBXScriptConnection? = nil

local function load(state: State, clip: Clip, looped: boolean): AnimationTrack
	local track = state.controller.AnimatorService:GetTrack(state.character, clip.Track)
	track.Priority = clip.Priority
	track.Looped = looped

	return track
end

local function holdFov(key: string, fov: number?)
	local camera = Jloader.GetHandler("CameraHandler")
	if not camera or typeof(camera.HoldFov) ~= "function" then return end

	camera:HoldFov(key, fov)
end

--@ `HoldFov` eases too, but quickly; this is what makes it build and fade with the speed
local function open(target: number, dt: number)
	local settings = Config.Rush

	rush += (target - rush) * (1 - math.exp(-(if target > rush then settings.Open else settings.Close) * dt))
	holdFov(RUSH, if rush > 0.05 then rush else nil)
end

local function close()
	if closing then return end

	closing = RunService.RenderStepped:Connect(function(dt: number)
		open(0, dt)

		if rush > 0.05 then return end

		rush = 0

		if closing then
			closing:Disconnect()
			closing = nil
		end
	end)
end

local function dropCamera(drop: number?)
	local camera = Jloader.GetHandler("CameraHandler")
	if not camera then return end

	camera:HoldHeight(Config.Source, drop)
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

	if closing then
		closing:Disconnect()
		closing = nil
	end

	state.loop = load(state, loopClip(state), true)
	state.windup = windup

	windup:Play(Config.Windup.Fade, 1, Config.Windup.Speed)
	holdFov(Config.Source, Config.Fov)
	dropCamera(Config.CameraDrop)
end

function Feel.Step(state: State, dt: number)
	local speeds = Config.Rush.Speed

	open(if state.grade > 0 then Config.Rush.Fov * math.clamp((state.speed - speeds.Min) / (speeds.Max - speeds.Min), 0, 1) else 0, dt)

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

	holdFov(Config.Source, nil)
	close()
	dropCamera(nil)
end

return Feel
