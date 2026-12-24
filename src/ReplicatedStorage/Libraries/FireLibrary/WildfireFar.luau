--[[@
	**WildfireFar**: the front from a distance: one patch stands for a stretch of it about 50 studs wide, burning up through the trees
]]
local Paint = require("./Paint")
local Types = require("./Types")

return {
	Box = true,

	Layers = {
		Body = {
			Texture = Paint.Body,
			Color = Paint.Heat,
			Size = Paint.Curve({ 0, 14 }, { 0.3, 36, 6 }, { 1, 40, 6 }),
			Transparency = Paint.Curve({ 0, 0.6 }, { 0.12, 0 }, { 0.6, 0.05 }, { 1, 1 }),
			Lifetime = NumberRange.new(1.2, 2),
			Rate = 3,
			Speed = NumberRange.new(5, 11),
			Rotation = NumberRange.new(-15, 15),
			Brightness = 20,
			LightEmission = 0.3,
			FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4,
			FlipbookMode = Enum.ParticleFlipbookMode.OneShot,
			ZOffset = 3,
		},
		Tongues = {
			Texture = Paint.Licks,
			Color = Paint.Heat,
			Size = Paint.Curve({ 0, 12 }, { 0.25, 34, 8 }, { 0.6, 38, 9 }, { 1, 18, 5 }),
			Transparency = Paint.Curve({ 0, 0.4 }, { 0.15, 0 }, { 0.6, 0.1 }, { 1, 1 }),
			Lifetime = NumberRange.new(1, 1.8),
			Rate = 3,
			Speed = NumberRange.new(12, 24),
			SpreadAngle = Vector2.new(9, 9),
			Rotation = NumberRange.new(-12, 12),
			Acceleration = Vector3.new(0, 10, 0),
			Drag = 0.8,
			Brightness = 22,
			LightEmission = 0.3,
			FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4,
			FlipbookMode = Enum.ParticleFlipbookMode.OneShot,
			ZOffset = 4,
		},
	},

	Sink = 1,
} :: Types.Entry
