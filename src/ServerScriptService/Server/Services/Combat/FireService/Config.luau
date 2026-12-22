local Types = require("./Types")

return {
	Source = "Fire", --@ StatusService source `IsBurning` is held under, so being set alight again refreshes it instead of adding another
	Poll = 0.1, --@ Seconds between checks of everything burning
	Slack = 5, --@ Studs past `Fire.Config.Reach` the server allows for lag
	Cooldown = 0.15, --@ Seconds between one player's requests to light something

	Burn = {
		Seconds = 5, --@ How long a part burns from the last time it was set alight
		Interval = 0.5, --@ Seconds between hurts
		Damage = 1.25, --@ Each hurt with one part burning
		Extra = 0.5, --@ More for each other part: an arrow left alone to spread comes to 15.5
		Roll = 2, --@ Burning parts a dive or roll puts out, those with least left first; one puts out a single arrow
	},

	Spread = {
		After = 2, --@ Seconds a part burns before the fire takes one part next to it, once. That part goes out with it, so one arrow never burns more than two
	},

	Grip = { --@ Once it has this much of somebody, fire stops dying down by itself
		Parts = 4, --@ Burning parts from which it holds
		Every = 1.2, --@ Seconds between it taking another part
		Keep = 3, --@ Least seconds each burning part has left while it holds
	},

	Engulf = { --@ Every part burning: they go down and burn to death unless water puts them out
		Status = "IsEngulfed",
		Seconds = 4, --@ From full health to dead
		Ragdoll = 7, --@ Seconds they stay down
		Stagger = { speed = 7, lift = 5, spin = 0.4 }, --@ The fall, the way they were going
		Soot = 0.8, --@ Share of the body's colour kept at each hurt: burnt black by the end
	},

	Contact = { --@ Standing in a fire
		Catch = 0.3, --@ Seconds in the flames before the lowest part in them catches; running through is quicker than that
		Each = 0.8, --@ Seconds between the next ones, from the ground up
		Near = 7, --@ Studs from the root to a fire past which nobody is looked at closely; half a plant's size more for burning brush
		Again = 1, --@ Seconds a part burns down before staying in the flames sets it alight again
	},

	Touch = { --@ Somebody burning against somebody else
		Reach = 0.3, --@ Studs between a burning part and theirs
		Bone = 1.2, --@ The same for a mob, whose parts are points
		Near = 6, --@ Studs between two roots past which they aren't looked at
		After = 0.25, --@ Seconds touching before it catches; a push or grab lights them at once
		Safe = 4, --@ Seconds after going out that another body can't light them again
	},

	Held = { --@ A weapon with a `flame` (a torch), lit
		Touch = 0.35, --@ Studs round its wick that burn others
		Radius = 1.4, --@ Studs round it that light an arrow or another torch
		Again = 3, --@ Seconds before hitting the same victim lights them again
		Swing = 0.3, --@ Seconds into a swing its wick is looked for in the grass
		Soak = 1.5, --@ Times as fast as a campfire that rain puts it out
	},

	Brush = { --@ Grass and bushes on fire
		Tag = "WindGrass", --@ Tag that makes one grass; anything else `EnvironmentService:Plants` finds is a bush
		Seconds = { Grass = 9, Bush = 14 },
		Vary = 0.2, --@ Share of that it can be shorter or longer
		After = 2, --@ Seconds before it spreads, once
		Chance = 0.62, --@ Of taking each plant beside it
		Fade = 0.85, --@ Times that for every plant between it and the first
		Each = 3, --@ Most plants one can light
		Generations = 5, --@ Most plants in a row from the first, so a meadow never burns end to end
		Most = 40, --@ Alight at once on the server
		Half = { Grass = 0.25, Bush = 0.42 }, --@ Share of a plant's width from its middle that counts as its edge; blades thin out, solid bushes don't
		Gap = 1.2, --@ Studs between two of those edges it can cross
		Rise = 5, --@ Studs up or down
		Wind = 0.6, --@ How much more it takes downwind, and less upwind
		Slow = 7, --@ Studs a second under which somebody burning lights the plant they are in
		Stood = 0.5, --@ Seconds in it
		Soak = 3, --@ Times as fast as a campfire that rain puts it out
	},

	Shots = { --@ Burning arrows, followed to where they land
		Step = 1 / 30,
		Longest = 6, --@ Seconds
		Clear = 9, --@ Studs from the bow before plants it flies through catch, so shooting out of cover doesn't light the cover
		Inner = 0.7, --@ Share of a plant, from the middle, it has to fly through; the first one catches, as does the one it lands in
		Apart = 1.5, --@ Studs between the points of its path looked at
	},

	Weather = {
		Every = 0.5, --@ Seconds between looks at the sky and the air over every fire
		Body = 18, --@ Seconds a burning part loses for each share of a fire the rain puts out: 1.5 a second in rain, 3 in a storm
		Gust = 0.3, --@ Strength of a carrier's wash (0 to 1, `Carrier.Gust`) that blows a fire out
		Calm = 30, --@ Seconds without wind or rain before one of the map's own fires takes again by itself
	},

	Water = -0.5, --@ Height from the root that must be under water to put somebody out whole: about waist deep. Shallower, only the parts in it
} :: Types.Config
