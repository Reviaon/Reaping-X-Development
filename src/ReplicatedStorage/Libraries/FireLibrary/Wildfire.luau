--[[@
	**Wildfire**: one patch of a wildfire's front, on a flat box about 18 studs across
	- Two dozen burn at once, so each is few and big: about 10 particles from two emitters. Its sparks and smoke are `WildfireHaze`, one for every few patches
	- It lives about 3 seconds where it stands; the front moves because the next patch catches, never by sliding
]]
local Paint = require("./Paint")
local Types = require("./Types")

return {
	Box = true,

	Layers = {
		Body = {
			Texture = Paint.Body,
			Color = Paint.Heat,
			Size = Paint.Curve({ 0, 4 }, { 0.3, 11, 2 }, { 1, 12, 2 }),
			Transparency = Paint.Curve({ 0, 0.6 }, { 0.12, 0 }, { 0.6, 0.05 }, { 1, 1 }),
			Lifetime = NumberRange.new(0.8, 1.4),
			Rate = 4.5,
			Speed = NumberRange.new(2, 5),
			Rotation = NumberRange.new(-15, 15),
			Brightness = 20,
			LightEmission = 0.3,
			FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4,
			FlipbookMode = Enum.ParticleFlipbookMode.OneShot,
			ZOffset = 1,
		},
		Tongues = {
			Texture = Paint.Licks,
			Color = Paint.Heat,
			Size = Paint.Curve({ 0, 4 }, { 0.25, 12, 3 }, { 0.6, 13, 4 }, { 1, 6, 2 }),
			Transparency = Paint.Curve({ 0, 0.4 }, { 0.15, 0 }, { 0.6, 0.1 }, { 1, 1 }),
			Lifetime = NumberRange.new(0.7, 1.3),
			Rate = 5,
			Speed = NumberRange.new(5, 11),
			SpreadAngle = Vector2.new(10, 10),
			Rotation = NumberRange.new(-12, 12),
			Acceleration = Vector3.new(0, 9, 0),
			Drag = 1,
			Brightness = 22,
			LightEmission = 0.3,
			WindAffectsDrag = true,
			FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4,
			FlipbookMode = Enum.ParticleFlipbookMode.OneShot,
			ZOffset = 1.4,
		},
	},

	Catch = { Tongues = 2 },
	Sink = 1,
} :: Types.Entry
