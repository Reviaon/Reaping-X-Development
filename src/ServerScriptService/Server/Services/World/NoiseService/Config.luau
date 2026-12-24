local Types = require("./Types")

return {
	Merge = 12, --@ Studs: noises of one kind this close that nobody made count as one

	Racket = { --@ How much noise one player has been making lately, from 0 to 1 (`Racket`); it makes each further noise of theirs carry further
		Hold = 2.5, --@ Seconds of quiet before it starts to die down
		Fades = 12, --@ Seconds a full one then takes to die down
	},

	Feet = { --@ What `Sources/Feet` hears in how a player moves, measured by the server from where they are
		Poll = 0.25, --@ Seconds between looks
		Run = { From = 20, Full = 34, Most = 90 }, --@ Studs/s along the ground: silent under `From` (a walk is 10, a sprint 35), loudest at `Full`; past `Most` they were moved, not running
		Fall = { From = 58, Full = 115, Most = 260, Caught = 0.4 }, --@ Studs/s downward: an ordinary jump lands under `From`; it lands once they fall slower than `Caught` of their fastest
		Soles = Vector3.new(0, 2.5, 0), --@ From the root down to the feet, for telling ground from water
	},

	Fight = { --@ What `Sources/Fighting` hears in a fight
		Reach = 20, --@ Studs: a hit from nearer than this is heard at whoever struck; from further off, only the player it hurt cries out
		Swing = 0.5, --@ Loudness of a swing
		Blow = 0.6, --@ Loudness of a light hit
		Heavy = 30, --@ Damage at which a hit is as loud as it gets
	},
} :: Types.Config
