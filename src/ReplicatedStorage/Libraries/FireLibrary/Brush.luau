--[[@
	**Brush**: a burning tuft of grass or bush, on a box cut to the plant
	- Written for a tuft of the Forest's grass, about 6 studs across and 5 high; wider plants scale it
	- Few and big: a spreading fire is many of these at once, so each is 4 emitters that burn slowly
]]
local Paint = require("./Paint")
local Types = require("./Types")

return {
	Box = true,

	Layers = {
		Body = {
			Texture = Paint.Body,
			Color = Paint.Heat,
			Size = Paint.Curve({ 0, 1.2 }, { 0.3, 2.6, 0.5 }, { 1, 3, 0.5 }),
			Transparency = Paint.Curve({ 0, 0.5 }, { 0.12, 0 }, { 0.6, 0 }, { 1, 1 }),
			Lifetime = NumberRange.new(0.5, 0.95),
			Rate = 9,
			Speed = NumberRange.new(0.4, 1.2),
			Rotation = NumberRange.new(-15, 15),
			Brightness = 20,
			LightEmission = 0.3,
			FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4,
			FlipbookMode = Enum.ParticleFlipbookMode.OneShot,
			ZOffset = 0.6,
		},
		Tongues = {
			Texture = Paint.Licks,
			Color = Paint.Heat,
			Size = Paint.Curve({ 0, 1 }, { 0.25, 2.3, 0.5 }, { 0.6, 2.3, 0.6 }, { 1, 1.2, 0.4 }),
			Transparency = Paint.Curve({ 0, 0.4 }, { 0.15, 0 }, { 0.6, 0.1 }, { 1, 1 }),
			Lifetime = NumberRange.new(0.45, 0.9),
			Rate = 12,
			Speed = NumberRange.new(1, 3),
			SpreadAngle = Vector2.new(12, 12),
			Rotation = NumberRange.new(-12, 12),
			Acceleration = Vector3.new(0, 6, 0),
			Drag = 1.5,
			Brightness = 22,
			LightEmission = 0.3,
			FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4,
			FlipbookMode = Enum.ParticleFlipbookMode.OneShot,
			ZOffset = 0.8,
		},
		Embers = {
			Texture = Paint.Ember,
			Color = Paint.Heat,
			Size = Paint.Curve({ 0, 0.2, 0.08 }, { 0.5, 0.16, 0.06 }, { 1, 0 }),
			Transparency = Paint.Curve({ 0, 0 }, { 0.6, 0 }, { 1, 1 }),
			Lifetime = NumberRange.new(1, 2.4),
			Rate = 5,
			Speed = NumberRange.new(2, 6),
			SpreadAngle = Vector2.new(30, 30),
			Acceleration = Vector3.new(0, 4, 0),
			Drag = 1.2,
			Brightness = 45,
			LightEmission = 0.6,
			WindAffectsDrag = true,
			ZOffset = 1,
		},
		Smoke = {
			Texture = Paint.Smoke,
			Color = Paint.Soot,
			Size = Paint.Curve({ 0, 1.5 }, { 0.4, 4, 1 }, { 1, 7.5, 1.5 }),
			Transparency = Paint.Curve({ 0, 1 }, { 0.2, 0.55 }, { 0.6, 0.78 }, { 1, 1 }),
			Lifetime = NumberRange.new(2.2, 3.8),
			Rate = 2.5,
			Speed = NumberRange.new(3, 5),
			SpreadAngle = Vector2.new(12, 12),
			Rotation = NumberRange.new(-180, 180),
			RotSpeed = NumberRange.new(-20, 20),
			Acceleration = Vector3.new(0, 3, 0),
			Drag = 0.6,
			LightInfluence = 1,
			WindAffectsDrag = true,
			FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4,
			FlipbookMode = Enum.ParticleFlipbookMode.OneShot,
			ZOffset = -0.5,
		},
	},

	Light = { Color = Paint.Glow, Range = 20, Brightness = 0.9, Flicker = 0.45 },

	Catch = { Tongues = 5, Embers = 10 },
	After = { Layer = "Smoke", Seconds = 5 },
	Sink = 4,
} :: Types.Entry
