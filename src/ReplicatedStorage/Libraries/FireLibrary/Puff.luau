--[[@
	**Puff**: a fire put out: one burst of steam and smoke, then a thread of it off the hot wood
]]
local Paint = require("./Paint")
local Types = require("./Types")

return {
	Box = false,

	Layers = {
		Burst = {
			Texture = Paint.Smoke,
			Color = ColorSequence.new(Color3.fromRGB(150, 146, 142), Color3.fromRGB(110, 106, 104)),
			Size = Paint.Curve({ 0, 0.6 }, { 0.3, 2.2, 0.4 }, { 1, 4, 0.8 }),
			Transparency = Paint.Curve({ 0, 0.5 }, { 0.2, 0.6 }, { 1, 1 }),
			Lifetime = NumberRange.new(0.9, 1.8),
			Rate = 0,
			Speed = NumberRange.new(2, 5),
			SpreadAngle = Vector2.new(50, 50),
			Rotation = NumberRange.new(-180, 180),
			RotSpeed = NumberRange.new(-40, 40),
			Acceleration = Vector3.new(0, 2, 0),
			Drag = 2,
			LightInfluence = 1,
			WindAffectsDrag = true,
			FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4,
			FlipbookMode = Enum.ParticleFlipbookMode.OneShot,
		},
		Thread = {
			Texture = Paint.Smoke,
			Color = Paint.Soot,
			Size = Paint.Curve({ 0, 0.4 }, { 0.5, 1.2, 0.2 }, { 1, 2.4, 0.5 }),
			Transparency = Paint.Curve({ 0, 1 }, { 0.2, 0.72 }, { 1, 1 }),
			Lifetime = NumberRange.new(2, 3.5),
			Rate = 3,
			Speed = NumberRange.new(1, 1.8),
			SpreadAngle = Vector2.new(8, 8),
			Rotation = NumberRange.new(-180, 180),
			Acceleration = Vector3.new(0, 1.5, 0),
			Drag = 0.5,
			LightInfluence = 1,
			WindAffectsDrag = true,
			FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4,
			FlipbookMode = Enum.ParticleFlipbookMode.OneShot,
		},
	},

	Catch = { Burst = 9 },
	After = { Layer = "Thread", Seconds = 14 },
	Sink = 1,
} :: Types.Entry
