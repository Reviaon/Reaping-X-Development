local Paint = require("../Paint")
local Types = require("../Types")

local WHITE = Color3.new(1, 1, 1)

return {
	Materials = { Enum.Material.Snow },
	Sound = "Sand",
	Depth = 1.5,
	Quiver = 0.35,

	Chips = {
		{
			Count = NumberRange.new(4, 7),
			Least = Vector3.new(0.06, 0.05, 0.06),
			Most = Vector3.new(0.15, 0.12, 0.15),
			Speed = NumberRange.new(7, 17),
			Spread = 32,
			Life = NumberRange.new(0.5, 1),
			Shade = 1,
		},
	},

	Puffs = {
		{ Texture = Paint.Grit, Tint = true, Count = 1, Color = Paint.Shade(WHITE), Size = Paint.Fade(0.5, 2.2, 2.8), Transparency = Paint.Fade(0, 0.2, 1), Life = NumberRange.new(0.3, 0.4), Speed = NumberRange.new(3), Drag = 4, Spread = 0, Fall = 5, Glow = 0, Bright = 1 }, --@ Fine grit
		{ Texture = Paint.Haze, Tint = true, Count = 5, Color = Paint.Shade(WHITE), Size = Paint.Fade(0.4, 1.7, 2.6), Transparency = Paint.Fade(0.05, 0.45, 1), Life = NumberRange.new(0.5, 1.1), Speed = NumberRange.new(4, 14), Drag = 5, Spread = 24, Fall = 5, Glow = 0, Bright = 1 },
	},
} :: Types.Surface
