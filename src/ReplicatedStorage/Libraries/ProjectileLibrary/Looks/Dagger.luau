local Paint = require("../Paint")

local STEEL = Color3.fromRGB(232, 234, 236)

return {
	Trail = {
		At = 0.5, --@ From its middle, so the turning blade doesn't coil it
		Layers = {
			{ Width = 0.12, Life = 0.12, Color = Paint.Shade(STEEL), Transparency = Paint.Fade(0.4, 0.7, 1), Shape = Paint.Fade(1, 0.15), Glow = 0.1, Lit = 0.85 },
			{ Texture = Paint.Soft, Width = 0.6, Life = 0.35, Color = Paint.Shade(STEEL), Transparency = Paint.Fade(0.84, 0.92, 1), Shape = Paint.Fade(0.4, 1), Glow = 0.05, Lit = 0.9 },
		},
	},

	Motion = {
		Balance = 0.5,
		Spin = 0,
		Tumble = 4.5,
		Sway = { Angle = 0 },
	},

	Quiver = { Angle = 4, Rate = 22, Settle = 0.09 },

	Whiz = { Within = 11, Pitch = NumberRange.new(1.05, 1.35), Gain = 0.8 },
	Impact = { Pitch = NumberRange.new(1.08, 1.24), Gain = 0.85, Scale = 0.8 },
}
