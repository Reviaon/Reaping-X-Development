local Types = require("./Types")

local Build = {}

local function box(): BasePart
	local part = Instance.new("Part")
	part.Name = "Flame"
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Transparency = 1

	return part
end

local function apply(instance: Instance, settings: { [string]: any })
	for property, value in settings do
		(instance :: any)[property] = value
	end
end

local function streaksOf(entry: Types.Entry, root: Instance): ({ Trail }, { Attachment })
	if not entry.Streaks or not root:IsA("Attachment") then return {}, {} end

	local edges = { Instance.new("Attachment"), Instance.new("Attachment") }
	local streaks = {}

	for name, settings in entry.Streaks.Layers do
		local streak = Instance.new("Trail")
		streak.Name = name
		streak.FaceCamera = true
		streak.Attachment0 = edges[1]
		streak.Attachment1 = edges[2]
		streak.Enabled = false
		apply(streak, settings)
		streak.Parent = root

		table.insert(streaks, streak)
	end

	return streaks, edges
end

function Build.Make(name: string, entry: Types.Entry): Types.Flame
	local root: BasePart | Attachment = if entry.Box then box() else Instance.new("Attachment")
	local emitters: { [string]: ParticleEmitter } = {}
	local longest = 0

	for layer, settings in entry.Layers do
		local emitter = Instance.new("ParticleEmitter")
		emitter.Name = layer
		emitter.LightEmission = 0
		emitter.LightInfluence = 0
		emitter.EmissionDirection = Enum.NormalId.Top
		emitter.Enabled = false
		apply(emitter, settings)
		emitter.Parent = root

		emitters[layer] = emitter
		longest = math.max(longest, emitter.Lifetime.Max)
	end

	local light: PointLight? = nil

	if entry.Light then
		local made = Instance.new("PointLight")
		made.Color = entry.Light.Color
		made.Range = entry.Light.Range
		made.Brightness = 0
		made.Parent = root
		light = made
	end

	local streaks, edges = streaksOf(entry, root)

	return {
		Name = name,
		Entry = entry,
		Root = root,
		Emitters = emitters,
		Light = light,
		Streaks = streaks,
		Edges = edges,
		Seed = math.random() * 1000,
		Scale = 0,
		Amount = 1,
		Strength = 0,
		Night = 0,
		Glow = 1,
		Lit = false,
		Longest = longest,
		Offset = CFrame.identity,
	}
end

function Build.Size(flame: Types.Flame, scale: number, amount: number, strength: number)
	if flame.Scale == scale and flame.Amount == amount and flame.Strength == strength then return end

	local size = scale * (0.45 + 0.55 * strength)

	flame.Scale = scale
	flame.Amount = amount
	flame.Strength = strength

	for layer, emitter in flame.Emitters do
		local settings = flame.Entry.Layers[layer]
		local keypoints = {}

		for _, keypoint in (settings.Size :: NumberSequence).Keypoints do
			table.insert(keypoints, NumberSequenceKeypoint.new(keypoint.Time, keypoint.Value * size, keypoint.Envelope * size))
		end

		emitter.Size = NumberSequence.new(keypoints)
		emitter.Rate = settings.Rate * amount * (0.5 + 0.5 * strength)
	end
end

local function mix(day: ColorSequence, night: ColorSequence, share: number): ColorSequence
	local keypoints = {}

	for index, keypoint in day.Keypoints do
		local dark = night.Keypoints[index] or keypoint
		table.insert(keypoints, ColorSequenceKeypoint.new(keypoint.Time, keypoint.Value:Lerp(dark.Value, share)))
	end

	return ColorSequence.new(keypoints)
end

function Build.Shade(flame: Types.Flame, share: number, glow: number)
	local night = flame.Entry.Night
	if not night or (flame.Night == share and flame.Glow == glow) then return end

	flame.Night = share
	flame.Glow = glow

	for layer, shade in night do
		local emitter, settings = flame.Emitters[layer], flame.Entry.Layers[layer]
		if not emitter then continue end

		emitter.Color = mix(settings.Color, shade.Color, share)
		emitter.LightInfluence = settings.LightInfluence + (shade.LightInfluence - settings.LightInfluence) * share
		emitter.Brightness = 1 + (glow - 1) * share
	end
end

function Build.Lift(flame: Types.Flame, buried: number)
	for layer, emitter in flame.Emitters do
		emitter.ZOffset = (flame.Entry.Layers[layer].ZOffset or 0) + buried
	end
end

return Build
