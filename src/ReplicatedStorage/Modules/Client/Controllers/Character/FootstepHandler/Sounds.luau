local SoundService = game:GetService("SoundService")

local Jloader = require("@game/ReplicatedStorage/JLoader")

local Config = require("./Config")
local Types = require("./Types")

local Sounds = {}

local silent: SoundGroup? = nil

local function share(range: NumberRange, value: number): number
	return math.clamp((value - range.Min) / (range.Max - range.Min), 0, 1)
end

local function between(range: NumberRange, at: number): number
	return range.Min + (range.Max - range.Min) * at
end

--@ Roblox's own script turns its sounds back up as it plays them, so they go to a group that is off.
local function muted(): SoundGroup
	if silent and silent.Parent then return silent end

	local group = Instance.new("SoundGroup")
	group.Name = Config.Sounds.Muted
	group.Volume = 0
	group.Parent = SoundService
	silent = group

	return group
end

local function footstep(leg: BasePart, surface: string, gain: number, rate: number?)
	Jloader.GlobalFunctions.SoundService:TryPlay(`{Config.Sounds.Steps}.{surface}`, { Parent = leg, Gain = gain, Rate = rate })
end

local function later(seconds: number, part: BasePart, path: string, gain: number, rate: number?)
	local function play()
		if part.Parent then
			Jloader.GlobalFunctions.SoundService:TryPlay(path, { Parent = part, Gain = gain, Rate = rate })
		end
	end

	if seconds > 0 then
		task.delay(seconds, play)
	else
		play()
	end
end

function Sounds.Step(leg: BasePart, ground: Types.Ground, speed: number)
	footstep(leg, ground.Surface, between(Config.Sounds.Gain, share(Config.Sounds.Speed, speed)))
end

--@ The ground alone. `times` is how much louder than a landing on the feet from that high, `rate` how much deeper
function Sounds.Land(leg: BasePart, ground: Types.Ground, drop: number, times: number?, rate: number?)
	local surface = ground.Surface
	local gain = between(Config.Landing.Gain, share(Config.Landing.Drop, drop)) * (times or 1)
	local path = `{Config.Sounds.Lands}.{Config.Landing.Shared[surface] or surface}`

	if not Jloader.GlobalFunctions.SoundService:TryPlay(path, { Parent = leg, Gain = gain, Rate = rate }) then
		footstep(leg, surface, gain, rate)
	end
end

--@ A whole body coming down on its feet: the ground, deeper, then its weight and its clothes
function Sounds.Feet(leg: BasePart, ground: Types.Ground, drop: number)
	local settings = Config.Landing
	local at = share(settings.Drop, drop)

	Sounds.Land(leg, ground, drop, nil, settings.Rate)

	for _, layer in settings.Layers do
		later(layer.At or 0, leg, layer.Sound, between(layer.Gain, at), layer.Rate)
	end
end

--@ The rest of a landing rolled out of, from how far into its clip the body already is
function Sounds.Roll(root: BasePart, from: number, speed: number)
	for _, cue in Config.Landing.Roll.Cues do
		if cue.At >= from then
			later((cue.At - from) / math.max(speed, 0.1), root, cue.Sound, cue.Gain, cue.Rate)
		end
	end
end

function Sounds.MuteDefaults(root: BasePart)
	for _, name in Config.Sounds.Mute do
		local default = root:FindFirstChild(name)

		if default and default:IsA("Sound") then
			default.SoundGroup = muted()
		end
	end
end

return Sounds
