--[[@
	**Signal**: the smoke over a campfire, tall enough to stand out of the forest and give the camp away
	- **Height** is `Speed` over `Lifetime`: about 230 studs against a canopy of 100. It leans with the wind
	- **Dark by day,** because pale smoke is lost against the clouds; **by night** the fire lights its foot and the rest stays paler than the sky
	- **Few and big,** about 48 particles a fire: low graphics levels cap particles over the whole screen, and a column that takes them all starves every other effect
	- `Night` colours go with `Color`'s key for key, at the same times
]]
local Paint = require("./Paint")
local Types = require("./Types")

return {
	Box = false,

	Layers = {
		Column = {
			Texture = Paint.Smoke,
			Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromRGB(62, 58, 60)),
				ColorSequenceKeypoint.new(0.08, Color3.fromRGB(50, 52, 58)),
				ColorSequenceKeypoint.new(0.25, Color3.fromRGB(60, 64, 74)),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(104, 111, 128)),
			}),
			Size = Paint.Curve({ 0, 2.4, 0.4 }, { 0.08, 12, 2 }, { 0.35, 30, 5 }, { 1, 66, 10 }),
			Transparency = Paint.Curve({ 0, 1 }, { 0.03, 0.08 }, { 0.45, 0.12 }, { 0.75, 0.42 }, { 1, 1 }),
			Lifetime = NumberRange.new(17, 20),
			Rate = 2.6,
			Speed = NumberRange.new(10, 13),
			SpreadAngle = Vector2.new(3, 3),
			Rotation = NumberRange.new(-180, 180),
			RotSpeed = NumberRange.new(-8, 8),
			Acceleration = Vector3.new(0, 4, 0),
			Drag = 0.3,
			LightInfluence = 0.6,
			WindAffectsDrag = true,
			FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4,
			FlipbookMode = Enum.ParticleFlipbookMode.OneShot,
		},
	},

	Night = {
		Column = {
			Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromRGB(226, 112, 56)),
				ColorSequenceKeypoint.new(0.08, Color3.fromRGB(176, 100, 66)),
				ColorSequenceKeypoint.new(0.25, Color3.fromRGB(122, 112, 118)),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(122, 138, 164)),
			}),
			LightInfluence = 0,
		},
	},

	Sink = 1,
} :: Types.Entry
