local Paint = require("@game/ReplicatedStorage/Libraries/FireLibrary/Paint")

local Types = require("./Types")

return {
	Layers = { --@ What is drawn, each on its own grid over the ground: a cell lights as the front reaches it and burns out where it stands
		Flames = {
			Look = "Wildfire", --@ `Libraries/FireLibrary` module
			Cell = 18, --@ Studs between cells
			Near = 0, --@ Studs from the camera it is drawn from
			Range = 130, --@ And to
			Most = 28, --@ Nearest at once: with the emitters in its look, what a layer costs
			Lift = 0.5, --@ Studs over the ground
			Size = Vector3.new(17, 1, 17), --@ Box it burns over
			Scale = NumberRange.new(0.95, 1.45), --@ Each its own size
			Late = 0, --@ Seconds after the front has passed that it burns on
		},
		Haze = {
			Look = "WildfireHaze",
			Cell = 42,
			Near = 0,
			Range = 170,
			Most = 6,
			Lift = 1,
			Size = Vector3.new(40, 1, 40),
			Late = 0,
			Leaves = true, --@ Smokes on for a while
		},
		Far = {
			Look = "WildfireFar",
			Cell = 46,
			Near = 112,
			Range = 900,
			Most = 12,
			Lift = 3,
			Size = Vector3.new(46, 2, 46),
			Scale = NumberRange.new(0.8, 1.2),
			Late = 0.8,
		},
		Pall = {
			Look = "WildfirePall",
			Cell = 84,
			Near = 45,
			Range = 2600,
			Most = 11,
			Lift = 14,
			Size = Vector3.new(76, 4, 76),
			Scale = NumberRange.new(0.9, 1.3),
			Late = 6,
			Glow = true, --@ Lit from below at night
		},
	},

	Glow = { --@ The light it throws: a few lights that follow it, on a grid of their own
		Lights = 4,
		Cell = 38,
		Near = 0,
		Range = 190,
		Most = 9, --@ Nearest cells they pick from
		Late = 0,
		Lift = 9,
		Color = Paint.Glow,
		Reach = 60, --@ Studs each lights
		Brightness = 6,
		Flicker = 0.25, --@ Share of it that wavers
		Pace = 4, --@ How quickly
		Follow = 1.6, --@ How quickly one moves on to its next cell
		Hop = 70, --@ Studs it moves; past that it fades out and in again
		Fade = 0.9,
	},

	Jitter = 0.36, --@ Share of a cell each is off its middle
	Grow = 0.9, --@ Seconds one takes to full height

	Ground = { --@ What a cell stands on, looked for from above
		Up = 160, --@ Studs over the zones' middle it is looked for from
		Down = 580, --@ And how far down from there
		Folder = { "World", "Map" },
		Through = { "WindTree", "WindFoliage", "WindGrass", "Burnt" }, --@ Tags on what isn't ground: canopy and plants
		Tries = 8, --@ Most of those looked through
		Skip = 3, --@ Studs under one the next look starts
	},

	Roar = {
		Start = "Environment.Fire.Start", --@ Once, as it starts
		Fresh = 3, --@ Seconds in that still count as starting
		Sounds = { "Environment.Fire.Roar", "Environment.Fire.Crackle" }, --@ `SoundLibrary` paths, at the nearest of it
		Layers = { "Flames", "Far", "Pall" }, --@ Where it is heard from
		Follow = 2.5, --@ How quickly it moves to the next nearest
		Into = 9, --@ Seconds the rest takes to swell under `Start`
		FadeIn = 5, --@ And on its own, for whoever joins later
		FadeOut = 4,
	},
} :: Types.Config
