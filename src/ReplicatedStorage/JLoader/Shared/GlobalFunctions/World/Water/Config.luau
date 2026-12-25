local Types = require("./Types")

return {
	Tag = "Water", --@ CollectionService tag on every water volume; the part is the water, its top face the surface
	DryStatuses = { InOpening = true }, --@ Under these a character passes through water untouched: no splash, crest, spray or underwater view (the opening scene rises through a lake, inside its tube)
	Tilt = 0.5, --@ How far off vertical a face may lean and still be read as the top
	Bed = { --@ A part can stop short of the bed under it, as over a third of the Forest's big lake does. What is between them is still water,
		Reach = 16, --@ down to the first solid thing under it, this many studs at most
		Slack = 0.5, --@ A point this far into that is on the bed, not under it
	},
} :: Types.Config
