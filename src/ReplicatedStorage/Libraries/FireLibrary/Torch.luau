--[[@
	**Torch**: a lit torch's wick, in the hand
	- From Jae's lit torch, its flame locked to the wick so it isn't left behind by a walk; embers and smoke come loose
	- Swung, a short hot streak follows it
	- Its light is what it is carried for: much further than an arrow's
]]
local Paint = require("./Paint")
local Types = require("./Types")

return {
	Box = false,

	Layers = {
		Heart = {
			Texture = Paint.Body,
			Color = Paint.Heat,
			Size = Paint.Curve({ 0, 0.4 }, { 0.3, 0.72, 0.08 }, { 1, 0.8, 0.1 }),
			Transparency = Paint.Curve({ 0, 0.4 }, { 0.12, 0 }, { 0.6, 0 }, { 1, 1 }),
			Lifetime = NumberRange.new(0.4, 0.75),
			Rate = 9,
			Speed = NumberRange.new(0.15),
			Rotation = NumberRange.new(-12, 12),
			Brightness = 25,
			LightEmission = 0.3,
			FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4,
			FlipbookMode = Enum.ParticleFlipbookMode.OneShot,
			LockedToPart = true,
			ZOffset = 0.2,
		},
		Licks = {
			Texture = Paint.Licks,
			Color = Paint.Heat,
			Size = Paint.Curve({ 0, 0.35 }, { 0.25, 0.75, 0.1 }, { 0.6, 0.75, 0.12 }, { 1, 0.4, 0.1 }),
			Transparency = Paint.Curve({ 0, 0.4 }, { 0.15, 0 }, { 0.6, 0.1 }, { 1, 1 }),
			Lifetime = NumberRange.new(0.3, 0.6),
			Rate = 14,
			Speed = NumberRange.new(0),
			Acceleration = Vector3.new(0, 4, 0),
			Rotation = NumberRange.new(-12, 12),
			Brightness = 25,
			LightEmission = 0.3,
			FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4,
			FlipbookMode = Enum.ParticleFlipbookMode.OneShot,
			LockedToPart = true,
			ZOffset = 0.3,
		},
		Embers = {
			Texture = Paint.Ember,
			Color = Paint.Heat,
			Size = Paint.Curve({ 0, 0.1, 0.04 }, { 0.5, 0.09, 0.04 }, { 1, 0 }),
			Transparency = Paint.Curve({ 0, 0 }, { 0.6, 0 }, { 1, 1 }),
			Lifetime = NumberRange.new(0.5, 1.2),
			Rate = 5,
			Speed = NumberRange.new(0.5, 2),
			SpreadAngle = Vector2.new(50, 50),
			Acceleration = Vector3.new(0, 3, 0),
			Drag = 2,
			Brightness = 45,
			LightEmission = 0.6,
		},
		Smoke = {
			Texture = Paint.Smoke,
			Color = Paint.Soot,
			Size = Paint.Curve({ 0, 0.25 }, { 0.5, 0.7, 0.15 }, { 1, 1.3, 0.3 }),
			Transparency = Paint.Curve({ 0, 1 }, { 0.25, 0.78 }, { 1, 1 }),
			Lifetime = NumberRange.new(0.9, 1.6),
			Rate = 3,
			Speed = NumberRange.new(0.5, 1.2),
			SpreadAngle = Vector2.new(20, 20),
			Rotation = NumberRange.new(-180, 180),
			Acceleration = Vector3.new(0, 2.5, 0),
			Drag = 1,
			LightInfluence = 1,
			FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4,
			FlipbookMode = Enum.ParticleFlipbookMode.OneShot,
			ZOffset = -0.2,
		},
	},

	Light = { Color = Paint.Glow, Range = 24, Brightness = 1.2, Flicker = 0.3 },

	Streaks = {
		Width = 0.5,
		Layers = {
			Heat = {
				Lifetime = 0.09,
				MinLength = 0.12,
				Color = ColorSequence.new({
					ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 150, 70)),
					ColorSequenceKeypoint.new(0.3, Color3.fromRGB(235, 80, 30)),
					ColorSequenceKeypoint.new(1, Color3.fromRGB(90, 20, 8)),
				}),
				Transparency = Paint.Curve({ 0, 0.45 }, { 0.4, 0.8 }, { 1, 1 }),
				WidthScale = Paint.Curve({ 0, 1 }, { 1, 0.15 }),
				Brightness = 1.6,
				LightEmission = 0.7,
				LightInfluence = 0,
			},
		},
	},

	Catch = { Licks = 3, Embers = 12 },
	After = { Layer = "Smoke", Seconds = 3 },
	Sink = 20, --@ It gutters for its last 20 seconds, so its holder sees to find a fire
	Stand = 0.24, --@ Studs over the wick the flame's middle is drawn at
} :: Types.Entry
