--[[@
	**Glints**: sparks of sun on the waves, thickest under the sun.
	- **The sun's road:** the lower the sun, the more they gather in a warm band under it (`LowSun`).
	- **By daylight only**, and fewer in a storm.
	- **Cheap:** a few attachments hop over the water, each throwing one spark a hop.
]]

local Lighting = game:GetService("Lighting")

local Types = require("../Types")

local RISEN = 0.04

local Glints = {}
Glints.__index = Glints

function Glints.new(body: Types.LayerHost, settings: Types.GlintSettings): Types.Layer
	local self = setmetatable({}, Glints)

	self.Body, self.Settings = body, settings
	self.Owed, self.Turn, self.Veil = 0, 0, 0
	self.Random = Random.new()
	self.Emitters = {} :: { ParticleEmitter }
	self.Part = Instance.new("Part")
	self.Part.Name = "WaterGlints"
	self.Part.Anchored = true
	self.Part.CanCollide, self.Part.CanQuery, self.Part.CanTouch, self.Part.CastShadow = false, false, false, false
	self.Part.Transparency = 1
	self.Part.Size = Vector3.one * 0.1
	self.Part.CFrame = body.Surface.CFrame

	for _ = 1, settings.Points do
		local attachment = Instance.new("Attachment")
		local emitter = Instance.new("ParticleEmitter")
		emitter.Enabled = false
		emitter.Texture = settings.Texture
		emitter.Color = ColorSequence.new(settings.Color)
		emitter.LightEmission = 1
		emitter.LightInfluence = 0
		emitter.Brightness = settings.Brightness
		emitter.Speed = NumberRange.new(0)
		emitter.Lifetime = settings.Lifetime
		emitter.Rotation = NumberRange.new(-25, 25)
		emitter.RotSpeed = NumberRange.new(-40, 40)
		emitter.ZOffset = 0.5
		emitter.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.35, 0.05),
			NumberSequenceKeypoint.new(1, 1),
		})
		emitter.Parent = attachment
		attachment.Parent = self.Part
		table.insert(self.Emitters, emitter)
	end

	self.Part.Parent = body.Folder

	return (self :: any) :: Types.Layer
end

function Glints:Update(_: number, focus: Vector3, delta: number)
	local settings: Types.GlintSettings = self.Settings
	local body: Types.LayerHost = self.Body
	local sun = Lighting:GetSunDirection()
	local day = math.clamp(sun.Y / RISEN, 0, 1) * (1 - body.Field.Storm) * (1 - self.Veil)
	local high = math.clamp(sun.Y / settings.HighSun, 0, 1)
	local low = settings.LowSun
	local at = body.Surface.CFrame:PointToObjectSpace(focus)

	if day <= 0.02 or at.Y < 0 or at.Y > settings.Height then
		self.Owed = 0
		return
	end

	self.Owed = math.min(self.Owed + settings.Rate * day * delta, #self.Emitters)

	local flat = body.Surface.CFrame:VectorToObjectSpace(sun)
	local bearing = math.atan2(flat.Z, flat.X)
	local map = body.Map :: Types.ShoreMap
	local color = ColorSequence.new(low.Color:Lerp(settings.Color, high))
	local spread = math.rad(math.lerp(low.Spread, settings.Spread, high))
	local gathered = math.lerp(low.UnderSun, settings.UnderSun, high)
	local scale = math.lerp(low.Scale, 1, high)

	while self.Owed >= 1 do
		self.Owed -= 1
		self.Turn = self.Turn % #self.Emitters + 1

		local random: Random = self.Random
		local toward = random:NextNumber() < gathered
		local angle = if toward then bearing + spread * (random:NextNumber() + random:NextNumber() - 1) else random:NextNumber(0, 2 * math.pi)
		local share = random:NextNumber()
		local reach = math.lerp(settings.Reach.Min, settings.Reach.Max, share * share)
		local x, z = at.X + math.cos(angle) * reach, at.Z + math.sin(angle) * reach

		if math.abs(x) < body.Surface.SizeX / 2 and math.abs(z) < body.Surface.SizeZ / 2 and map:Distance(x, z) > settings.Clearance then
			local emitter: ParticleEmitter = self.Emitters[self.Turn]
			local size = random:NextNumber(settings.Size.Min, settings.Size.Max) * (1 + reach / settings.Grow) * scale
			local point = emitter.Parent :: Attachment

			point.Position = Vector3.new(x, body:HeightLocal(x, z) + settings.Lift, z)
			emitter.Color = color
			emitter.Size = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0),
				NumberSequenceKeypoint.new(0.35, size),
				NumberSequenceKeypoint.new(1, 0),
			})
			emitter:Emit(1)
		end
	end
end

function Glints:SetVeil(veil: number)
	self.Veil = veil
end

function Glints:Destroy()
	self.Part:Destroy()
end

return Glints
