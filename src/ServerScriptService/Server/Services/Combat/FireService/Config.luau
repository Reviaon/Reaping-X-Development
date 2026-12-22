local Types = require("./Types")

return {
	Source = "Fire", --@ StatusService source `IsBurning` is held under, so being set alight again refreshes it instead of adding another
	Poll = 0.1, --@ Seconds between checks of everything burning
	Slack = 5, --@ Studs past `Fire.Config.Reach` the server allows for lag
	Cooldown = 0.15, --@ Seconds between one player's requests to light an arrow

	Burn = {
		Seconds = 5, --@ How long a part burns from the last time it was set alight
		Interval = 0.5, --@ Seconds between hurts
		Damage = 1.25, --@ Each hurt with one part burning
		Extra = 0.5, --@ More for each other part: an arrow left alone to spread comes to 15.5
		Dive = 1.75, --@ Seconds a dive or roll beats off every part; three put a fresh one out
	},

	Spread = {
		After = 2, --@ Seconds a part burns before the fire takes one part next to it, once. That part goes out with it, so one arrow never burns more than two
	},

	Contact = { --@ Standing in a fire
		Catch = 0.3, --@ Seconds in the flames before what is in them catches; running or rolling through is quicker than that
		Near = 7, --@ Studs from the root to a fire past which nobody is looked at closely
		Again = 1, --@ Seconds a part burns down before staying in the flames sets it alight again
	},

	Water = -0.5, --@ Height from the root that must be under water to put somebody, or their arrow, out: about waist deep
} :: Types.Config
