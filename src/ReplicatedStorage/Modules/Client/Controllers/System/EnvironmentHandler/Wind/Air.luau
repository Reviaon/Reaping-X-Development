local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Jloader = require(ReplicatedStorage:WaitForChild("JLoader"))

local Config = require("./Config")
local Types = require("./Types")

local Air = {}

local playing: { [string]: Sound } = {}
local wait = 0

function Air.Step(air: Types.Air, delta: number, open: number)
	local settings = Config.Air
	local Sounds = Jloader.GlobalFunctions.SoundService
	wait -= delta

	if wait > 0 then return end

	wait = settings.Every

	local cover = if open < 0 then 0 else settings.Indoors + (1 - settings.Indoors) * open
	local level = math.clamp(air.Power / settings.Full, 0, 1.6) * cover

	for name, bed in settings.Beds do
		local sound: Sound? = playing[name]

		if not sound or not sound.Parent then
			sound = Sounds:TryPlay(bed.Sound, { Looped = true, Volume = 0 })
			if not sound then continue end

			playing[name] = sound
		end

		Sounds:Tune(sound :: Sound, {
			Volume = (bed.Calm + (bed.Gust - bed.Calm) * air.Front) * level,
			PlaybackSpeed = 1 + bed.Pitch * air.Front,
		}, settings.Every)
	end
end

return Air
