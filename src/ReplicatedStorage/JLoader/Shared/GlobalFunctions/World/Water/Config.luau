local Types = require("./Types")

return {
	Tag = "Water", --@ CollectionService tag on every water volume; the part is the water, its top face the surface
	DryStatuses = { InOpening = true }, --@ Under these a character passes through water untouched: no splash, crest, spray or underwater view (the opening scene rises through a lake, inside its tube)
	Tilt = 0.5, --@ How far off vertical a face may lean and still be read as the top
} :: Types.Config
