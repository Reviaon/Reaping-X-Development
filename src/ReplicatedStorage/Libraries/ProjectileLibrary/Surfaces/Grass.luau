--[[@
	**Grass**: turf over soil, so a shot throws up brown dirt and a few torn blades, whatever green the ground is
]]
local Paint = require("../Paint")
local Types = require("../Types")

local SOIL = Color3.fromRGB(88, 64, 44)
local DUST = Color3.fromRGB(132, 108, 82)

return {
	Materials = { Enum.Material.Grass },
	Sound = "Sand",
	Depth = 1.25,
	Quiver = 0.6,

	Chips = {
		{ --@ Clods
			Count = NumberRange.new(5, 9),
			Least = Vector3.new(0.05, 0.05, 0.05),
			Most = Vector3.new(0.17, 0.12, 0.16),
			Speed = NumberRange.new(8, 20),
			Spread = 34,
			Life = NumberRange.new(0.6, 1.3),
			Shade = 1,
			Color = SOIL, --@ Instead of the surface's own
			Material = Enum.Material.Ground,
		},
		{ --@ Blades
			Count = NumberRange.new(3, 6),
			Least = Vector3.new(0.03, 0.02, 0.16),
			Most = Vector3.new(0.06, 0.02, 0.36),
			Speed = NumberRange.new(5, 14),
			Spread = 46,
			Life = NumberRange.new(0.8, 1.5),
			Shade = 0.9,
			Fall = 26,
			Drag = 2.5,
		},
	},

	Puffs = {
		{ Texture = Paint.Grit, Count = 1, Color = Paint.Shade(SOIL), Size = Paint.Fade(0.5, 2.2, 2.8), Transparency = Paint.Fade(0, 0.2, 1), Life = NumberRange.new(0.3, 0.4), Speed = NumberRange.new(3), Drag = 4, Spread = 0, Fall = 5, Glow = 0, Bright = 1 },
		{ Texture = Paint.Haze, Count = 3, Color = Paint.Shade(DUST), Size = Paint.Fade(0.3, 1.3, 1.8), Transparency = Paint.Fade(0.2, 0.55, 1), Life = NumberRange.new(0.35, 0.7), Speed = NumberRange.new(4, 11), Drag = 5, Spread = 24, Fall = 4, Glow = 0, Bright = 1 },
	},
} :: Types.Surface
