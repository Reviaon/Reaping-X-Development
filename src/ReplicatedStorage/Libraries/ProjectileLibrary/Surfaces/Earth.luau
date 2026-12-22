local Paint = require("../Paint")
local Types = require("../Types")

local WHITE = Color3.new(1, 1, 1)

return {
	Materials = { Enum.Material.Ground, Enum.Material.Mud },
	Sound = "Sand",
	Depth = 1.25,
	Quiver = 0.6,

	Chips = {
		{
			Count = NumberRange.new(6, 10),
			Least = Vector3.new(0.07, 0.06, 0.07),
			Most = Vector3.new(0.2, 0.14, 0.2),
			Speed = NumberRange.new(8, 20),
			Spread = 34,
			Life = NumberRange.new(0.6, 1.3),
			Shade = 0.72,
		},
	},

	Puffs = {
		{ Texture = Paint.Grit, Tint = true, Count = 1, Color = Paint.Shade(WHITE), Size = Paint.Fade(0.5, 2.2, 2.8), Transparency = Paint.Fade(0, 0.2, 1), Life = NumberRange.new(0.3, 0.4), Speed = NumberRange.new(3), Drag = 4, Spread = 0, Fall = 5, Glow = 0, Bright = 1 }, --@ Fine grit
		{ Texture = Paint.Haze, Tint = true, Count = 3, Color = Paint.Shade(WHITE), Size = Paint.Fade(0.4, 1.6, 2.2), Transparency = Paint.Fade(0.05, 0.45, 1), Life = NumberRange.new(0.4, 0.8), Speed = NumberRange.new(4, 12), Drag = 5, Spread = 24, Fall = 4, Glow = 0, Bright = 1 },
	},
} :: Types.Surface
