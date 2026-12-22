--[[@
	**Arrow**: a burning arrowhead, on the string and in the air
	- The flame is locked to the head, so it can't be left behind by a moving bow; only embers and smoke come loose
	- **In flight** two streaks do the work the flame is too small for: a short hot one, and thin smoke that hangs a moment along its path, back to whoever shot it
]]
local Paint = require("./Paint")
local Types = require("./Types")

return {
	Box = false,

	Layers = {
		Flames = {
			Texture = Paint.Licks,
			Color = Paint.Heat,
			Size = Paint.Curve({ 0, 0.22 }, { 0.25, 0.42, 0.05 }, { 0.6, 0.42, 0.06 }, { 1, 0.26, 0.06 }),
			Transparency = Paint.Curve({ 0, 0.4 }, { 0.15, 0 }, { 0.6, 0.1 }, { 1, 1 }),
			Lifetime = NumberRange.new(0.25, 0.42),
			Rate = 18,
			Speed = NumberRange.new(0),
			Acceleration = Vector3.new(0, 3, 0),
			Rotation = NumberRange.new(-15, 15),
			Brightness = 22,
			LightEmission = 0.3,
			FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4,
			FlipbookMode = Enum.ParticleFlipbookMode.OneShot,
			LockedToPart = true,
			ZOffset = 0.1,
		},
		Embers = { --@ Shed as it flies
			Texture = Paint.Ember,
			Color = Paint.Heat,
			Size = Paint.Curve({ 0, 0.09, 0.04 }, { 0.4, 0.09, 0.04 }, { 1, 0 }),
			Transparency = Paint.Curve({ 0, 0 }, { 0.6, 0 }, { 1, 1 }),
			Lifetime = NumberRange.new(0.3, 0.8),
			Rate = 9,
			Speed = NumberRange.new(0.5, 2),
			SpreadAngle = Vector2.new(180, 180),
			Acceleration = Vector3.new(0, -4, 0),
			Drag = 2,
			Brightness = 45,
			LightEmission = 0.6,
		},
		Smoke = {
			Texture = Paint.Smoke,
			Color = Paint.Soot,
			Size = Paint.Curve({ 0, 0.15 }, { 0.5, 0.4, 0.1 }, { 1, 0.8, 0.2 }),
			Transparency = Paint.Curve({ 0, 1 }, { 0.25, 0.78 }, { 1, 1 }),
			Lifetime = NumberRange.new(0.7, 1.2),
			Rate = 3,
			Speed = NumberRange.new(0.2, 0.6),
			SpreadAngle = Vector2.new(180, 180),
			Rotation = NumberRange.new(-180, 180),
			Acceleration = Vector3.new(0, 2.5, 0),
			Drag = 1,
			LightInfluence = 1,
			FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4,
			FlipbookMode = Enum.ParticleFlipbookMode.OneShot,
			ZOffset = -0.1,
		},
	},

	Light = { Color = Paint.Glow, Range = 8, Brightness = 0.9, Flicker = 0.4 },

	Streaks = {
		Width = 0.26,
		Layers = {
			Heat = {
				Lifetime = 0.07,
				MinLength = 0.05,
				Color = ColorSequence.new({
					ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 150, 70)),
					ColorSequenceKeypoint.new(0.3, Color3.fromRGB(235, 80, 30)),
					ColorSequenceKeypoint.new(1, Color3.fromRGB(90, 20, 8)),
				}),
				Transparency = Paint.Curve({ 0, 0.3 }, { 0.4, 0.72 }, { 1, 1 }),
				WidthScale = Paint.Curve({ 0, 1 }, { 1, 0.15 }),
				Brightness = 1.6,
				LightEmission = 0.7,
				LightInfluence = 0,
			},
			Smoke = {
				Lifetime = 0.9,
				MinLength = 1,
				Color = Paint.Soot,
				Transparency = Paint.Curve({ 0, 1 }, { 0.08, 0.8 }, { 0.5, 0.9 }, { 1, 1 }),
				WidthScale = Paint.Curve({ 0, 0.4 }, { 1, 1.6 }),
				LightInfluence = 1,
			},
		},
	},

	Catch = { Flames = 3, Embers = 10 },
	After = { Layer = "Smoke", Seconds = 1.5 },
	Sink = 1.5,
	Stand = 0.13, --@ Studs over the head the flame is drawn at, so its foot is on the head whichever way the arrow points
} :: Types.Entry
