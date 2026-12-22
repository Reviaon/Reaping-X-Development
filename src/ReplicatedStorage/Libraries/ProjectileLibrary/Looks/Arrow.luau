local Paint = require("../Paint")

local FEATHER = Color3.fromRGB(240, 238, 230)

return {
	Trail = {
		At = 0.95,
		Layers = {
			{ Width = 0.1, Life = 0.12, Color = Paint.Shade(FEATHER), Transparency = Paint.Fade(0.35, 0.65, 1), Shape = Paint.Fade(1, 0.1), Glow = 0.15, Lit = 0.8 },
			{ Texture = Paint.Soft, Width = 0.55, Life = 0.5, Color = Paint.Shade(FEATHER), Transparency = Paint.Fade(0.8, 0.88, 1), Shape = Paint.Fade(0.35, 1), Glow = 0.05, Lit = 0.9 },
		},
	},

	Motion = {
		Balance = 0.38,
		Spin = 5,
		Sway = { Angle = 4.5, Rate = 13, Settle = 0.13 }, --@ The shaft kicks off the string and straightens
	},

	Quiver = { Angle = 5, Rate = 19, Settle = 0.12 },

	Whiz = {
		Within = 14,
		Pitch = NumberRange.new(0.86, 1.22),
	},

	Impact = {
		Pitch = NumberRange.new(0.93, 1.08),
		Gain = 1,
		Scale = 1,
	},
}
