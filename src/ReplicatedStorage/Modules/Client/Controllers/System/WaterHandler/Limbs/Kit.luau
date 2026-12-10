local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require("../Config")
local Types = require("../Types")

local Kit = {}

local templates: { [string]: Instance } = {}

local function find(path: { string }): Instance?
	local cached = templates[table.concat(path, ".")]
	if cached then return cached end

	local found: Instance? = ReplicatedStorage

	for _, segment in path do
		found = found and found:FindFirstChild(segment)
	end

	if found then
		templates[table.concat(path, ".")] = found
	end

	return found
end

local function scaled(sequence: NumberSequence, scale: number): NumberSequence
	local keys = {}

	for _, key in sequence.Keypoints do
		table.insert(keys, NumberSequenceKeypoint.new(key.Time, key.Value * scale, key.Envelope * scale))
	end

	return NumberSequence.new(keys)
end

local function copy(source: ParticleEmitter, scale: number, parent: Attachment): Types.LimbEmitter
	local made = source:Clone()
	made.Size = scaled(source.Size, scale)
	made.Speed = NumberRange.new(source.Speed.Min * math.sqrt(scale), source.Speed.Max * math.sqrt(scale))
	made.Enabled = false
	made.LockedToPart = false
	made.Parent = parent

	return {
		Emitter = made,
		Rate = source.Rate,
		Burst = tonumber(source:GetAttribute("EmitCount")) or 1,
	}
end

local function host(name: string): Attachment
	local made = Instance.new("Attachment")
	made.Name = name
	made.Parent = workspace.Terrain

	return made
end

function Kit.Ready(): boolean
	local settings = Config.Limbs
	return find(settings.Wake) ~= nil and find(settings.Splash) ~= nil
end

function Kit.Wake(scale: number): (Attachment, { Types.LimbEmitter })
	local attachment = host("LimbWake")
	local list = {}
	local wake = find(Config.Limbs.Wake)

	for _, child in if wake then wake:GetDescendants() else {} do
		if child:IsA("ParticleEmitter") and child.Enabled then
			table.insert(list, copy(child, scale, attachment))
		end
	end

	return attachment, list
end

function Kit.Splash(): (Attachment, { Types.LimbEmitter }, ParticleEmitter?, Sound?)
	local settings = Config.Limbs
	local attachment = host("LimbSplash")
	local list = {}
	local wake = find(settings.Wake)
	local splash = find(settings.Splash)

	for _, child in if wake then wake:GetDescendants() else {} do
		if child:IsA("ParticleEmitter") and child.Enabled then
			table.insert(list, copy(child, settings.SplashScale, attachment))
		end
	end

	local ripple: ParticleEmitter? = nil
	local source = splash and splash:FindFirstChild(settings.Ripple, true)

	if source and source:IsA("ParticleEmitter") then
		ripple = copy(source, settings.RippleScale, attachment).Emitter
	end

	local sound: Sound? = nil
	local sourceSound = splash and splash:FindFirstChildWhichIsA("Sound", true)

	if sourceSound then
		local made = sourceSound:Clone()
		made.Volume = settings.SplashVolume
		made.Looped = false
		made.Parent = attachment
		sound = made
	end

	return attachment, list, ripple, sound
end

return Kit
