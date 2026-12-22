--[[@
	**Limb**: one burning piece of a body, on a box cut to that piece
	- Written for an R6 arm or leg (1 x 2 x 1): nothing here is drawn wider than the limb for long. Bigger and smaller pieces scale it
	- The same flames and colours as Jae's campfire, in 4 emitters
	- The light is one per body (`Glow`), not one per limb
]]
local Paint = require("./Paint")
local Types = require("./Types")

return {
	Box = true,

	Layers = {
		Cling = { --@ The fire on the limb itself, moving with it
			Texture = Paint.Body,
			Color = Paint.Heat,
			Size = Paint.Curve({ 0, 0.6, 0.1 }, { 0.3, 1.05, 0.15 }, { 1, 1.15, 0.15 }),
			Transparency = Paint.Curve({ 0, 0.5 }, { 0.12, 0 }, { 0.6, 0 }, { 1, 1 }),
			Lifetime = NumberRange.new(0.4, 0.75),
			Rate = 13,
			Speed = NumberRange.new(0),
			Rotation = NumberRange.new(-20, 20),
			Brightness = 22,
			LightEmission = 0.3,
			FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4,
			FlipbookMode = Enum.ParticleFlipbookMode.OneShot,
			LockedToPart = true,
			ZOffset = 0.7, --@ In front of the limb it starts inside
		},
		Tongues = { --@ Loose of the limb, so they lean back off a runner
			Texture = Paint.Licks,
			Color = Paint.Heat,
			Size = Paint.Curve({ 0, 0.5 }, { 0.25, 0.95, 0.15 }, { 0.6, 0.9, 0.2 }, { 1, 0.5, 0.15 }),
			Transparency = Paint.Curve({ 0, 0.4 }, { 0.15, 0 }, { 0.6, 0.1 }, { 1, 1 }),
			Lifetime = NumberRange.new(0.35, 0.65),
			Rate = 15,
			Speed = NumberRange.new(0, 0.6),
			SpreadAngle = Vector2.new(20, 20),
			Rotation = NumberRange.new(-15, 15),
			Acceleration = Vector3.new(0, 8, 0),
			Drag = 3,
			Brightness = 22,
			LightEmission = 0.3,
			FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4,
			FlipbookMode = Enum.ParticleFlipbookMode.OneShot,
			ZOffset = 0.75,
		},
		Embers = {
			Texture = Paint.Ember,
			Color = Paint.Heat,
			Size = Paint.Curve({ 0, 0.14, 0.06 }, { 0.5, 0.12, 0.05 }, { 1, 0 }),
			Transparency = Paint.Curve({ 0, 0 }, { 0.6, 0 }, { 1, 1 }),
			Lifetime = NumberRange.new(0.5, 1.3),
			Rate = 4,
			Speed = NumberRange.new(1, 3),
			SpreadAngle = Vector2.new(40, 40),
			Acceleration = Vector3.new(0, 4, 0),
			Drag = 2,
			Brightness = 45,
			LightEmission = 0.6,
			ZOffset = 0.8,
		},
		Smoke = { --@ Thin and dark: from far off, where somebody burning is; after, that they were
			Texture = Paint.Smoke,
			Color = Paint.Soot,
			Size = Paint.Curve({ 0, 0.4 }, { 0.4, 1.1, 0.3 }, { 1, 2.1, 0.5 }),
			Transparency = Paint.Curve({ 0, 1 }, { 0.2, 0.72 }, { 0.6, 0.84 }, { 1, 1 }),
			Lifetime = NumberRange.new(1.2, 2),
			Rate = 4,
			Speed = NumberRange.new(1, 2),
			SpreadAngle = Vector2.new(15, 15),
			Rotation = NumberRange.new(-180, 180),
			RotSpeed = NumberRange.new(-25, 25),
			Acceleration = Vector3.new(0, 3, 0),
			Drag = 1,
			LightInfluence = 1,
			FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4,
			FlipbookMode = Enum.ParticleFlipbookMode.OneShot,
			ZOffset = -0.3,
		},
	},

	Catch = { Tongues = 4, Embers = 8 }, --@ Thrown at once as it takes
	After = { Layer = "Smoke", Seconds = 2.5 }, --@ What goes on once the flame is out
	Sink = 1.5, --@ Seconds from the end it starts to die down
} :: Types.Entry
