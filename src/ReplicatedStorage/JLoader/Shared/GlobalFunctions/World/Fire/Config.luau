local Types = require("./Types")

return {
	Tag = "Fire", --@ On the flame itself, a Part or an Attachment, in a map or a placeable's model; anything carrying it lights arrows and burns whoever stands in it
	RadiusAttribute = "FireRadius", --@ Optional number on the tagged instance, in place of `Radius`
	Radius = 1.7, --@ Studs round the flame's middle that light an arrow's tip held in it, or an arrow shot through it
	Lift = 0.6, --@ Studs over the tagged instance the flame's middle is

	TouchAttribute = "FireTouch", --@ Optional number on the tagged instance, in place of `Touch`; 0 for a fire that never burns anyone
	Touch = { Part = 0.7, Attachment = 0.35 }, --@ Studs round the flame's core that burn a body: a campfire, a torch's wick
	Core = { -0.4, 0.4, 1.2 }, --@ Heights over a tagged Part its core is felt at; an Attachment's is only at `Lift`

	Status = "IsBurning", --@ Status on a character that is on fire (`StatusLibrary`); set only by the server's `FireService`
	Parts = "BurningParts", --@ Character attribute, set by the server: which parts of them burn, and the server time each goes out
	Seared = "SearedTo", --@ Character attribute, set by the server just before each burn tick: the health it leaves. A loss that lands there is the burn, not a hit, so nothing flinches at it
	Lit = "ProjectileLit", --@ Character attribute, set by the server: the arrow on their string is burning
	Reach = 8, --@ Studs from the body to a fire an arrow can be lit at
	Arrow = 20, --@ Seconds an arrow burns on the string before it goes out

	Kind = "FireKind", --@ Attribute on a fire each client draws itself, from the `FireLibrary` look of that name: `Brush` (burning grass and bushes), `Torch`. Without it, a fire has its own flame in its model
	Began = "FireBegan", --@ Attribute: the server time a fire was lit
	Ends = "FireEnds", --@ Attribute: the server time it burns out. Without it, a fire has no end of its own
	Fuel = "FireFuel", --@ Attribute: seconds of burning in a fire (a placeable's `Fuel`), and what was left if it was put out
	Signal = "FireSignal", --@ Attribute: the `FireLibrary` look of the smoke column that gives a fire away from afar (a placeable's `Signal`); a map's own fire can carry it too
	Out = "FireOut", --@ Attribute: why a fire is out (`Spent`, `Rain`, `Wind`); one with fuel left can be lit again

	Brush = { --@ Burning grass and bushes: a fire the size of the plant
		Kind = "Brush",
		Burnt = "Burnt", --@ Tag from the moment a plant catches; clients char it down as it burns, and it hides nobody from then on
		Share = 0.68, --@ How much of its width the fire is felt in
		Height = 0.7, --@ And of its height
		Reach = 0.5, --@ Studs past that a body catches at
	},

	Quench = "Quench", --@ Tag on water nobody swims in (a river's surface): being in it puts fire out, like the `Water` that is swum in
	QuenchDepth = 12, --@ Studs under a tagged part's top that count as in it
} :: Types.Config
