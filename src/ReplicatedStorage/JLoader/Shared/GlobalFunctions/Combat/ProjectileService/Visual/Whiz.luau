--[[@
	**Whiz**: a shot heard passing the local player's head
	- **At the pass:** the sound is started early, so its loudest moment lands as the shot goes by, from the point it goes by at
	- **Never the same twice:** a random take, at a pitch drawn from the look's range and kept clear of the last one
	- **Quiet otherwise:** not for the player's own shots, ones too far off, or ones that hit something (or them) first
	- **`Config.Whiz.Takes`** holds what was measured of each take. One not listed is played as it is
]]
local Players = game:GetService("Players")

local SoundService = require("../../../Effects/SoundService")
local ProjectileLibrary = require("@game/ReplicatedStorage/Libraries/ProjectileLibrary")

local Config = require("../Config")
local Path = require("../Path")

type Watch = { Look: ProjectileLibrary.Whiz, Take: number, Pitch: number, Lead: number }

local Whiz = {}

local random = Random.new()
local lastPitch, lastAt, lastTake = 0, 0, 0

local function head(): BasePart?
	local character = Players.LocalPlayer.Character
	local part = character and character:FindFirstChild("Head")
	return if part and part:IsA("BasePart") then part else nil
end

local function pitched(range: NumberRange): number
	local apart = (range.Max - range.Min) * Config.Whiz.Apart
	local pitch = lastPitch

	for _ = 1, 4 do
		pitch = random:NextNumber(range.Min, range.Max)
		if math.abs(pitch - lastPitch) >= apart then break end
	end

	return pitch
end

function Whiz.Watch(shot, look: ProjectileLibrary.Look): Watch?
	local player = Players.LocalPlayer
	if not player or (shot.Shooter and shot.Shooter == player.Character) then return nil end

	local entry = SoundService:Get(look.Whiz.Path)
	if not entry or #entry.Ids == 0 then return nil end

	local take = random:NextInteger(1, #entry.Ids)

	if take == lastTake and #entry.Ids > 1 and random:NextNumber() < Config.Whiz.Fresh then
		take = take % #entry.Ids + 1
	end

	local pitch = pitched(look.Whiz.Pitch)
	local measured = Config.Whiz.Takes[entry.Ids[take]]

	return { Look = look.Whiz, Take = take, Pitch = pitch, Lead = (if measured then measured.Peak else Config.Whiz.Peak) / pitch }
end

local function play(watch: Watch, point: Vector3, wait: number, nearness: number)
	local entry = SoundService:Get(watch.Look.Path)
	local measured = entry and Config.Whiz.Takes[entry.Ids[watch.Take]]

	SoundService:TryPlay(watch.Look.Path, {
		Position = point,
		Variant = watch.Take,
		PlaybackSpeed = watch.Pitch,
		StartAt = math.max((watch.Lead - wait) * watch.Pitch, 0),
		Gain = watch.Look.Gain * (if measured then measured.Gain else 1) * nearness,
	})
end

function Whiz.Step(watch: Watch, shot, t: number, params: RaycastParams): (boolean, number?)
	local part = head()
	if not part then return false, nil end

	local at, velocity = Path.At(shot, t), Path.VelocityAt(shot, t)
	local wait = (part.Position - at):Dot(velocity) / math.max(velocity:Dot(velocity), 1)

	if wait <= 0 then return true, nil end
	if wait > watch.Lead then return false, nil end

	local point = Path.At(shot, t + wait)
	local gap = (point - part.Position).Magnitude
	if gap > watch.Look.Within then return false, nil end

	local now = os.clock()
	if now - lastAt < Config.Whiz.Every then return true, nil end
	if workspace:Raycast(at, point - at, params) then return false, nil end

	local nearness = 1 - gap / watch.Look.Within

	lastAt, lastPitch, lastTake = now, watch.Pitch, watch.Take
	play(watch, point, wait, Config.Whiz.Far + (1 - Config.Whiz.Far) * nearness)

	return true, nearness
end

return Whiz
