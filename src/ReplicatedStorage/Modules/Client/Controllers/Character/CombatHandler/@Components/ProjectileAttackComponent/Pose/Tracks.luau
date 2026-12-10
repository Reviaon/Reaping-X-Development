local Config = require("../Config")
local Weapon = require("../Weapon")
local Stance = require("./Stance")

local Tracks = {}

local function markerName(projectile, key: string): string?
	local watched = Config.Watched[key]
	local markers = projectile.markers
	local name = watched and typeof(markers) == "table" and markers[watched.marker]
	return if typeof(name) == "string" then name else nil
end

local function holdWanted(state): boolean
	return state.phase == "Holding" or Stance.Under(state.stance, Config.ClipKey[state.phase])
end

local function swap(controller, state, projectile, key: string, name: string)
	local old = state.tracks[key]
	if not old.IsPlaying then return end

	local fade = Config.Fades.Stance
	local share = if old.Length > 0 then math.clamp(old.TimePosition / old.Length, 0, 1) else 0

	local track = controller.AnimatorService:PlayTrack(controller.Character, name, {
		Priority = Stance.Priority(state.stance, key),
		FadeTime = fade,
		Loop = old.Looped,
		Speed = Stance.Speed(controller.Character, projectile, state.stance, key),
	})

	if track.Length > 0 then
		track.TimePosition = share * track.Length

		if not old.Looped and old.Length > 0 then
			track:AdjustSpeed(old.Speed * track.Length / old.Length)
		end
	end

	old:Stop(fade)

	state.tracks[key] = track
	state.clips[key] = name

	if state.watching == key then
		Tracks.Watch(state, projectile, key, false)
	end
end

function Tracks.Stop(state, key: string, fade: number)
	local track = state.tracks[key]
	if not track then return end

	if track.IsPlaying then
		track:Stop(fade)
	end

	state.tracks[key] = nil
	state.clips[key] = nil
end

function Tracks.StopAll(state, fade: number)
	for key in state.tracks do
		Tracks.Stop(state, key, fade)
	end
end

function Tracks.Play(controller, state, id: string, projectile, key: string, loop: boolean, fade: number): number
	local name = Stance.Clip(id, projectile, state.stance, key, state.direction)
	local current = state.tracks[key]

	if loop and current and current.IsPlaying and state.clips[key] == name then
		return math.huge
	end

	local speed = Stance.Speed(controller.Character, projectile, state.stance, key)
	local track = controller.AnimatorService:PlayTrack(controller.Character, name, {
		Priority = Stance.Priority(state.stance, key),
		FadeTime = fade,
		Loop = loop,
		Speed = speed,
	})

	local start = Weapon.Start(projectile, key)
	local length = if track.Length > 0 then track.Length else Config.FallbackLength

	if start > 0 and track.Length > 0 then
		start = math.min(start, track.Length)
		track.TimePosition = start
	else
		start = 0
	end

	state.tracks[key] = track
	state.clips[key] = name

	return (length - start) / speed
end

function Tracks.Watch(state, projectile, key: string, reset: boolean)
	local name = markerName(projectile, key)
	local track = state.tracks[key]
	if not name or not track then return end

	local flag = Config.Watched[key].flag

	if state.markerConnection then
		state.markerConnection:Disconnect()
	end

	if reset then
		state[flag] = false
	end

	state.watching = key
	state.markerConnection = track:GetMarkerReachedSignal(name):Connect(function()
		state[flag] = true
	end)
end

function Tracks.Unwatch(state)
	if state.markerConnection then
		state.markerConnection:Disconnect()
		state.markerConnection = nil
	end

	state.watching = nil
	state.releaseMarked = nil
	state.nockMarked = nil
end

function Tracks.Layer(controller, state, id: string, projectile, fade: number)
	if holdWanted(state) then
		Tracks.Play(controller, state, id, projectile, "hold", true, fade)
	else
		Tracks.Stop(state, "hold", fade)
	end
end

function Tracks.Restance(controller, state, id: string, projectile, immediate: boolean)
	local stance = Stance.Of(controller, projectile)
	local direction = Stance.Direction(controller)
	local now = os.clock()

	if stance ~= state.wantStance or direction ~= state.wantDirection then
		state.wantStance, state.wantDirection, state.wantSince = stance, direction, now
	end

	if stance == state.stance and direction == state.direction then return end
	if not immediate and now - (state.wantSince or now) < Config.Stance.Settle then return end

	state.stance, state.direction = stance, direction

	for key, track in state.tracks do
		local name = Stance.Clip(id, projectile, stance, key, direction)

		if name ~= state.clips[key] then
			swap(controller, state, projectile, key, name)
		else
			track.Priority = Stance.Priority(stance, key)
		end
	end

	if state.phase ~= "Idle" then
		Tracks.Layer(controller, state, id, projectile, Config.Fades.Stance)
	end
end

function Tracks.Forget(state)
	state.stance, state.direction = nil, nil
	state.wantStance, state.wantDirection, state.wantSince = nil, nil, nil
end

return Tracks
