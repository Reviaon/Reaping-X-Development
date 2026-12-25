local Paint = require("@game/ReplicatedStorage/Libraries/ProjectileLibrary/Paint")

local Types = require("./Types")

local WHITE = Color3.new(1, 1, 1)
local EARTH = Color3.fromRGB(132, 108, 82)

return {
	Smooth = 0.05, --@ Seconds a posed body's speed is evened out over
	Sound = "Movement.Land.Limp",
	Gain = NumberRange.new(0.7, 1.3), --@ Times its volume, from a fall that barely hurts to a deadly one; so are the next two
	Shake = "HeavyLand", --@ ShakeLibrary shape, for the one who fell,
	Shaken = NumberRange.new(0.7, 1.6), --@ times this
	Dip = 0.9, --@ Studs their view gives under it, as from the hardest landing (`LandComponent`)

	Dust = {
		Range = 160, --@ Studs from the camera it is drawn within
		Soil = { [Enum.Material.Grass] = EARTH, [Enum.Material.LeafyGrass] = EARTH }, --@ Turf gives off the earth under it, not its own green
		Pale = 0.4, --@ Share of white in the ground's own colour; dust no paler than its floor can't be seen over it
		Least = 0.6, --@ Share of it from the lightest fall
		Over = 0.3, --@ Studs off the floor it starts
		Spokes = 8, --@ Ways round the body it is pushed out,
		Tilt = 9, --@ this many degrees up off the floor
		Out = { --@ Down each of them: a low ring, as the body shoves the dust away from under it
			{ Texture = Paint.Haze, Tint = true, Count = 3, Color = Paint.Shade(WHITE), Size = Paint.Fade(0.8, 2.8, 4), Transparency = Paint.Fade(0.2, 0.55, 0.82, 1), Life = NumberRange.new(0.7, 1.4), Speed = NumberRange.new(8, 20), Drag = 5, Spread = 14, Glow = 0, Bright = 1 },
		},
		Up = { --@ Straight off the middle
			{ Texture = Paint.Grit, Tint = true, Count = 2, Color = Paint.Shade(WHITE), Size = Paint.Fade(1.2, 3.4, 4.2), Transparency = Paint.Fade(0.15, 0.55, 1), Life = NumberRange.new(0.3, 0.5), Speed = NumberRange.new(2, 5), Drag = 4, Spread = 30, Fall = 5, Glow = 0, Bright = 1 },
		},
	},
} :: Types.Config
