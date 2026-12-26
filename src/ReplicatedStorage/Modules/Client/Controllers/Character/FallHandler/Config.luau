local FallLibrary = require("@game/ReplicatedStorage/Libraries/CharacterLibrary/FallLibrary")
local Paint = require("@game/ReplicatedStorage/Libraries/ProjectileLibrary/Paint")

local Types = require("./Types")

local WHITE = Color3.new(1, 1, 1)
local EARTH = Color3.fromRGB(132, 108, 82)

return {
	Smooth = 0.05, --@ Seconds a posed body's speed is evened out over
	Body = { "Movement.ThudSfx", "Movement.ClothSfx" }, --@ The weight and the clothes, over the ground's own landing sound (`FootstepHandler`). Folders of Sound instances (place-only), tuned in Studio
	Gain = NumberRange.new(1, 1.8), --@ Times the volume of all three, from a fall that barely hurts to a deadly one; `Shaken` runs over the same
	Light = { Speed = NumberRange.new(10, FallLibrary.Falling), Gain = NumberRange.new(0.4, 1) }, --@ Studs/s down a limp body hits the ground at to be heard, and to be heard in full; and the share of the volume over that
	Again = 0.35, --@ Seconds before the same body is heard hitting it again
	Shake = "HeavyLand", --@ ShakeLibrary shape, for the one who fell,
	Shaken = NumberRange.new(0.7, 1.6), --@ times this
	Dip = 0.9, --@ Studs their view gives under it, as from the hardest landing (`LandComponent`)

	Rush = { --@ A player falling through the air
		Sound = "Movement.ClothFreefall", --@ A Sound instance (place-only)
		From = 58, --@ Studs/s down it is started at, unheard,
		Speed = NumberRange.new(68, 130), --@ and heard over, up to its full volume: 12 studs of fall to 43. A sprint jump comes down at 64
		Gain = 1.4, --@ Times the sound's own volume there
		Rate = NumberRange.new(0.94, 1.08), --@ Times its speed over the same
		Fade = 0.08, --@ Seconds it is cut off in
		Moved = 400, --@ Studs/s past which another player's body was moved, not falling
		Barred = { "IsSwimming", "IsClimbing", "InPairScene", "InOpening" }, --@ Character attributes, any one true, under which nothing is falling
	},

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
