--[[@
	**Gait**: one unhurried stride, whichever clip is drawing it
	- **Rate:** every clip plays at its own set pace and never speeds up with the body
	- **Phase:** a clip that takes over starts on the same foot as the one it replaces
	- **Direction:** which of a set's four clips a heading needs, and how far the body turns to meet it
]]
local Config = require("@self/Config")
local Types = require("@self/Types")

type Direction = Types.Direction

local Gait = {}

local function stateOf(controller): Types.State
	return controller:Scope(Config.Scope)
end

local function wrap(angle: number): number
	return (angle + 180) % 360 - 180
end

function Gait.Play(controller, name: string, priority: Enum.AnimationPriority, fade: number): AnimationTrack
	local track = controller.AnimatorService:GetTrack(controller.Character, name)
	local clip = Config.Clips[name]
	local state = stateOf(controller)
	local phase = if state.phase and state.at and os.clock() - state.at <= Config.Keep then state.phase else 0

	track.Priority = priority
	track.Looped = true
	track:Play(fade, 1, if clip and clip.Rate then clip.Rate else 1)

	if clip and track.Length > 0 then
		track.TimePosition = (phase + clip.Phase) % 1 * track.Length
	end

	return track
end

function Gait.Follow(controller, name: string, track: AnimationTrack)
	local clip = Config.Clips[name]
	if not clip or track.Length <= 0 then return end

	local state = stateOf(controller)
	state.phase = (track.TimePosition / track.Length - clip.Phase) % 1
	state.at = os.clock()
end

function Gait.Angle(heading: Vector3): number
	return math.deg(math.atan2(heading.X, -heading.Z))
end

function Gait.Direction(angle: number, current: Direction?): Direction
	local sides = Config.Sides
	local off = math.abs(angle)
	local side: Direction = if angle > 0 then "Right" else "Left"
	local from, to = sides.From, sides.To

	if current == "Left" or current == "Right" then
		from -= sides.Stick
		to += sides.Stick
	elseif current == "Forward" then
		from += sides.Stick
	elseif current == "Backward" then
		to -= sides.Stick
	end

	return if off < from then "Forward" elseif off > to then "Backward" else side
end

function Gait.Turn(angle: number, direction: Direction): number
	local ahead = if direction == "Forward" then 0 elseif direction == "Backward" then 180 elseif direction == "Right" then 90 else -90

	return wrap(angle - ahead)
end

function Gait.Body(turn: number): number
	return -math.rad(math.clamp(turn * Config.Body.Share, -Config.Body.Most, Config.Body.Most))
end

return Gait
