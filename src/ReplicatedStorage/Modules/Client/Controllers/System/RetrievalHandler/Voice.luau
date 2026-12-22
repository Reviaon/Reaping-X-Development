local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Jloader = require(ReplicatedStorage:WaitForChild("JLoader"))

local RetrievalLibrary = require("@game/ReplicatedStorage/Libraries/CharacterLibrary/RetrievalLibrary")

local Config = require("./Config")
local Types = require("./Types")

local Voice = {}

local function follow(layer: Types.VoiceLayer)
	local sound, template = layer.Sound, layer.Template

	if sound.SoundId ~= template.SoundId then
		sound.SoundId = template.SoundId
		sound:Play()
	end

	sound.RollOffMode = template.RollOffMode
	sound.RollOffMinDistance = template.RollOffMinDistance
	sound.RollOffMaxDistance = template.RollOffMaxDistance
end

function Voice.Make(rig: Types.Rig): Types.Voice
	local SoundService = Jloader.GlobalFunctions.SoundService
	local layers: { Types.VoiceLayer } = {}

	for _, path in SoundService:Paths(Config.Sound.Heard) do
		local entry = SoundService:Get(path)
		local template = entry and entry.Templates and entry.Templates[entry.Ids[1]]
		if not template then continue end

		local sound = SoundService:Play(path, { Parent = rig.Root, Volume = 0, Looped = true })

		if sound then
			table.insert(layers, { Sound = sound, Template = template })
		end
	end

	return { Layers = layers, Volume = 0, Pitch = 1 }
end

function Voice.Step(voice: Types.Voice, at: Vector3, plan: RetrievalLibrary.Plan, now: number, eye: Vector3?, velocity: Vector3, acceleration: Vector3, elapsed: number)
	local settings = Config.Sound
	local share = math.clamp(math.min((now - plan.Start) / settings.Fade, (plan.Gone - now) / settings.Fade), 0, 1)
	local strain = math.clamp(acceleration.Magnitude / settings.Strain.Full, 0, 1)
	local toward = if eye then eye - at else Vector3.zero
	local closing = if toward.Magnitude > 1 then velocity:Dot(toward.Unit) else 0
	local pitch = (1 + math.clamp(closing / settings.Carries, -settings.Bend, settings.Bend)) * (1 + settings.Strain.Pitch * strain)
	local blend = 1 - math.exp(-settings.Follow * elapsed)

	voice.Pitch += (pitch - voice.Pitch) * blend
	voice.Volume += ((1 + settings.Strain.Volume * strain) * share - voice.Volume) * blend

	for _, layer in voice.Layers do
		follow(layer)
		layer.Sound.Volume = layer.Template.Volume * voice.Volume
		layer.Sound.PlaybackSpeed = layer.Template.PlaybackSpeed * voice.Pitch
	end
end

return Voice
