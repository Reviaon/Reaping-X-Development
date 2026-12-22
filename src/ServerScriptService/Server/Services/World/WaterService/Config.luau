local Types = require("./Types")

return {
	Map = { "World", "Map" }, --@ Under Workspace: where MapService builds maps (each a child named after it)
	Tag = "StylizedWater", --@ CollectionService tag of the water parts surveyed
	Attribute = "Shore", --@ Attribute the survey is kept in; the same as StylizedWater's `ShoreAttribute`
	Survey = {
		Cell = 4, --@ Studs between looks at the bed; the foam's fit to the banks doesn't depend on it, small rocks do
		Above = 3.5, --@ Studs over the water each look starts, under branches and arches
		Reach = 63, --@ Studs down it looks; the deepest the survey can hold is 63.75
		Least = 0.6, --@ Studs of water under which a spot counts as bank
		Probe = 0.4, --@ Studs across the box that finds rocks tall enough to swallow the look's start
		Hidden = 0.95, --@ Transparency at or past which a part isn't part of the bed
		Skips = 4, --@ Hidden parts one look may pass through
		Budget = 0.003, --@ Seconds of each frame the survey may take
	},
} :: Types.Config
