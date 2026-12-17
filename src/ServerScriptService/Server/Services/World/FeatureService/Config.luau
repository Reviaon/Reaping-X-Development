local Types = require("./Types")

return {
	Map = { "World", "Map" }, --@ Under Workspace: where MapService builds an arena's map (each map a child named after it)
	Start = "Start", --@ The event a match starting runs: an arena feature with `On = "Start"`
	Delay = 0, --@ Seconds after the map is built (the tributes let off their platforms) before the match's `Start` features run
} :: Types.Config
