--[[@
	**Stone**: rock, concrete, brick and anything no other surface lists
]]
local Paint = require("../Paint")
local Types = require("../Types")

local WHITE = Color3.new(1, 1, 1)

return {
	Materials = {},
	Sound = "Rock",
	Depth = 0.5, --@ Times how far a projectile usually sinks in
	Quiver = 1.15, --@ Times how much it shakes once stuck
	Skip = 13, --@ Degrees off the surface or under that a shot skips along it instead of sticking

	Chips = { --@ Bits of the very surface that was struck, in its own material and colour
		{
			Count = NumberRange.new(5, 8),
			Least = Vector3.new(0.06, 0.06, 0.06),
			Most = Vector3.new(0.16, 0.12, 0.2),
			Speed = NumberRange.new(9, 26),
			Spread = 48,
			Life = NumberRange.new(0.7, 1.5),
			Shade = 0.92, --@ Times the surface's colour
		},
	},

	Puffs = {
		{ Texture = Paint.Crack, Count = 1, Color = Paint.Shade(Color3.fromRGB(24, 22, 20)), Size = Paint.Fade(0.8, 0.8), Transparency = Paint.Fade(0.5, 0.55, 0.65, 1), Life = NumberRange.new(5, 6), Speed = NumberRange.new(0.01), Drag = 0, Spread = 0, Glow = 0, Bright = 1, Facing = Enum.ParticleOrientation.VelocityPerpendicular, Flat = true }, --@ The crack it leaves round the point
		{ Texture = Paint.Grit, Tint = true, Count = 1, Color = Paint.Shade(WHITE), Size = Paint.Fade(0.5, 2.2, 2.8), Transparency = Paint.Fade(0, 0.2, 1), Life = NumberRange.new(0.3, 0.4), Speed = NumberRange.new(3), Drag = 4, Spread = 0, Fall = 5, Glow = 0, Bright = 1 }, --@ Fine grit
		{ Texture = Paint.Haze, Tint = true, Count = 3, Color = Paint.Shade(WHITE), Size = Paint.Fade(0.3, 1.3, 1.8), Transparency = Paint.Fade(0.1, 0.45, 1), Life = NumberRange.new(0.35, 0.7), Speed = NumberRange.new(4, 11), Drag = 6, Spread = 30, Fall = 2, Glow = 0, Bright = 1 }, --@ Dust
		{ Texture = Paint.Soft, Count = 4, Color = Paint.Shade(Color3.fromRGB(255, 236, 200), Color3.fromRGB(255, 170, 80)), Size = Paint.Fade(0.09, 0.03), Transparency = Paint.Fade(0, 0.2, 1), Life = NumberRange.new(0.08, 0.2), Speed = NumberRange.new(18, 42), Drag = 2, Spread = 50, Fall = 60, Glow = 0.8, Bright = 2, Facing = Enum.ParticleOrientation.VelocityParallel, Squash = Paint.Fade(1.6, 0.8) }, --@ A few sparks off the point
	},
} :: Types.Surface
