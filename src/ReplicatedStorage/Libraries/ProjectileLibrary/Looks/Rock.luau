--[[@
	**Rock**: a stone thrown by hand
	- **Barely a trail:** it is small and slow, and its tumbling says the rest
	- **Its own knocks** (`Weapons.Rock.Impact`): stone on stone, dirt or wood, each bounce quieter than the last
]]
local Paint = require("../Paint")

local AIR = Color3.fromRGB(226, 222, 214)

return {
	Trail = {
		At = 0.5,
		Layers = {
			{ Texture = Paint.Soft, Width = 0.45, Life = 0.22, Color = Paint.Shade(AIR), Transparency = Paint.Fade(0.86, 0.94, 1), Shape = Paint.Fade(0.6, 1), Glow = 0, Lit = 0.9 },
		},
	},

	Motion = {
		Balance = 0.5,
		Spin = 0.4,
		Tumble = 2.6,
		Sway = { Angle = 0 },
	},

	Whiz = { Within = 9, Pitch = NumberRange.new(0.5, 0.62), Gain = 0.7 },
	Impact = { Sound = "Weapons.Rock.Impact", Pitch = NumberRange.new(0.93, 1.08), Gain = 1, Quiet = 0.1, Full = 80, Scale = 0.7 },
}
