local Paint = require("../Paint")
local Types = require("../Types")

local WHITE = Color3.new(1, 1, 1)

return {
	Materials = { Enum.Material.Sand, Enum.Material.Salt, Enum.Material.Pebble },
	Sound = "Sand",
	Depth = 1.4,
	Quiver = 0.4,

	Chips = {
		{
			Count = NumberRange.new(4, 7),
			Least = Vector3.new(0.04, 0.04, 0.04),
			Most = Vector3.new(0.09, 0.08, 0.09),
			Speed = NumberRange.new(8, 20),
			Spread = 30,
			Life = NumberRange.new(0.5, 1),
			Shade = 1,
		},
	},

	Puffs = {
		{ Texture = Paint.Grit, Tint = true, Count = 1, Color = Paint.Shade(WHITE), Size = Paint.Fade(0.5, 2.2, 2.8), Transparency = Paint.Fade(0, 0.2, 1), Life = NumberRange.new(0.3, 0.4), Speed = NumberRange.new(3), Drag = 4, Spread = 0, Fall = 5, Glow = 0, Bright = 1 }, --@ Fine grit
		{ Texture = Paint.Haze, Tint = true, Count = 5, Color = Paint.Shade(WHITE), Size = Paint.Fade(0.3, 1.4, 2.1), Transparency = Paint.Fade(0.05, 0.45, 1), Life = NumberRange.new(0.4, 0.95), Speed = NumberRange.new(5, 17), Drag = 5, Spread = 20, Fall = 8, Glow = 0, Bright = 1 },
	},
} :: Types.Surface
