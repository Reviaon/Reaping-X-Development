--[[@
	**WildfireHaze**: the sparks and close smoke over a stretch of a wildfire's front, on a box about 40 studs across
	- One does for five or six patches of flame (`Wildfire`), so neither costs an emitter for each
	- It smokes on for a while where the front has been
]]
local Paint = require("./Paint")
local Types = require("./Types")

return {
	Box = true,

	Layers = {
		Embers = {
			Texture = Paint.Ember,
			Color = Paint.Heat,
			Size = Paint.Curve({ 0, 0.35, 0.12 }, { 0.5, 0.28, 0.1 }, { 1, 0 }),
			Transparency = Paint.Curve({ 0, 0 }, { 0.7, 0 }, { 1, 1 }),
			Lifetime = NumberRange.new(2, 4.5),
			Rate = 9,
			Speed = NumberRange.new(8, 18),
			SpreadAngle = Vector2.new(35, 35),
			Acceleration = Vector3.new(0, 3, 0),
			Drag = 0.9,
			Brightness = 45,
			LightEmission = 0.6,
			WindAffectsDrag = true,
			ZOffset = 1,
		},
		Smoke = {
			Texture = Paint.Smoke,
			Color = Paint.Soot,
			Size = Paint.Curve({ 0, 9 }, { 0.4, 22, 4 }, { 1, 34, 6 }),
			Transparency = Paint.Curve({ 0, 1 }, { 0.12, 0.25 }, { 0.5, 0.45 }, { 1, 1 }),
			Lifetime = NumberRange.new(2.6, 4),
			Rate = 2.4,
			Speed = NumberRange.new(9, 14),
			SpreadAngle = Vector2.new(12, 12),
			Rotation = NumberRange.new(-180, 180),
			RotSpeed = NumberRange.new(-20, 20),
			Acceleration = Vector3.new(0, 3, 0),
			Drag = 0.5,
			LightInfluence = 1,
			WindAffectsDrag = true,
			FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4,
			FlipbookMode = Enum.ParticleFlipbookMode.OneShot,
			ZOffset = -2,
		},
	},

	Catch = { Embers = 8, Smoke = 2 },
	After = { Layer = "Smoke", Seconds = 4 },
	Sink = 1,
} :: Types.Entry
