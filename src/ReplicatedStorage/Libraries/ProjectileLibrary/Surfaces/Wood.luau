local Paint = require("../Paint")
local Types = require("../Types")

return {
	Materials = { Enum.Material.Wood, Enum.Material.WoodPlanks, Enum.Material.Cardboard },
	Names = { "wood", "table", "crate", "plank", "trunk", "desk" }, --@ Words in the name of a bare plastic part that mark it as this
	Sound = "Wood",
	Depth = 0.9,
	Quiver = 1,

	Chips = {
		{
			Count = NumberRange.new(5, 8),
			Least = Vector3.new(0.03, 0.03, 0.16),
			Most = Vector3.new(0.06, 0.05, 0.46),
			Speed = NumberRange.new(7, 21),
			Spread = 42,
			Life = NumberRange.new(0.8, 1.7),
			Shade = 1.25,
		},
	},

	Puffs = {
		{ Texture = Paint.Haze, Tint = true, Count = 2, Color = Paint.Shade(Color3.new(1, 1, 1)), Size = Paint.Fade(0.3, 1.1, 1.5), Transparency = Paint.Fade(0.05, 0.45, 1), Life = NumberRange.new(0.3, 0.55), Speed = NumberRange.new(3, 8), Drag = 6, Spread = 26, Fall = 2, Glow = 0, Bright = 1 },
	},
} :: Types.Surface
