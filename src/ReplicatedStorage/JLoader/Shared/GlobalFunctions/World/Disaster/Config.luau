local Types = require("./Types")

return {
	Fresh = 0.1, --@ Seconds a read of the plan is kept, as mobs and effects ask for it many times a frame
	Fray = 0.12, --@ Share of a sector's width its sides wander by, so a disaster doesn't end on a ruled line
	Attributes = { --@ On Workspace, written by `DisasterService` once per disaster
		Kind = "Disaster", --@ `EnvironmentLibrary/Disasters` name; missing when there is none
		Sector = "DisasterSector", --@ Zone it strikes, by name
		Centre = "DisasterCentre", --@ Vector3: the middle of the clock
		Bearing = "DisasterBearing", --@ Radians round that to the sector's middle
		Half = "DisasterHalf", --@ Radians to each of its sides
		From = "DisasterFrom", --@ Studs from the centre it starts at
		To = "DisasterTo", --@ And ends at
		Warn = "DisasterWarn", --@ Server time its warning begins
		Start = "DisasterStart", --@ Server time it strikes
		Until = "DisasterUntil", --@ Server time it stops spreading; early if something puts an end to it
		Seed = "DisasterSeed", --@ What makes its edge ragged in its own way
	},
} :: Types.Config
