--[[@
	**WildfirePall**: a wildfire's smoke, one of a wall of columns. They stand where it has burnt, so they show from anywhere in the arena which sector it is in
	- Its foot is lit from below; the rest is darker than a campfire's (`Signal`) and about three times as wide, so the two are never mistaken
	- `Night` colours go with `Color`'s key for key, at the same times
]]
local Paint = require("./Paint")
local Types = require("./Types")

return {
	Box = true,

	Layers = {
		Column = {
			Texture = Paint.Smoke,
			Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromRGB(150, 78, 44)),
				ColorSequenceKeypoint.new(0.1, Color3.fromRGB(62, 50, 48)),
				ColorSequenceKeypoint.new(0.35, Color3.fromRGB(44, 44, 50)),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(92, 94, 104)),
			}),
			Size = Paint.Curve({ 0, 16, 4 }, { 0.12, 52, 10 }, { 0.4, 100, 14 }, { 1, 170, 20 }),
			Transparency = Paint.Curve({ 0, 1 }, { 0.05, 0.1 }, { 0.45, 0.18 }, { 0.75, 0.5 }, { 1, 1 }),
			Lifetime = NumberRange.new(8, 11),
			Rate = 1.6,
			Speed = NumberRange.new(34, 46),
			SpreadAngle = Vector2.new(6, 6),
			Rotation = NumberRange.new(-180, 180),
			RotSpeed = NumberRange.new(-6, 6),
			Acceleration = Vector3.new(0, 4, 0),
			Drag = 0.25,
			LightInfluence = 0.6,
			WindAffectsDrag = true,
			FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4,
			FlipbookMode = Enum.ParticleFlipbookMode.OneShot,
			ZOffset = -6,
		},
	},

	Night = {
		Column = {
			Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 118, 52)),
				ColorSequenceKeypoint.new(0.1, Color3.fromRGB(188, 86, 48)),
				ColorSequenceKeypoint.new(0.35, Color3.fromRGB(104, 66, 58)),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(70, 74, 90)),
			}),
			LightInfluence = 0,
		},
	},

	Catch = { Column = 3 },
	Sink = 1,
} :: Types.Entry
