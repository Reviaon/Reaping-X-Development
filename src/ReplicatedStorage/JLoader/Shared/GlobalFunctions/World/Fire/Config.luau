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
	Lit = "ProjectileLit", --@ Character attribute, set by the server: the arrow on their string is burning
	Reach = 8, --@ Studs from the body to a fire an arrow can be lit at
	Arrow = 20, --@ Seconds an arrow burns on the string before it goes out
} :: Types.Config
