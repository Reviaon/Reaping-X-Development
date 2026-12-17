--[[@
	**Glass config**: which parts are breakable glass, and how they're marked
	- **Found by look** (Jae: the map's separate glass panes all wear one MaterialVariant): any part whose `MaterialVariant` is in `Variants` and is flat enough (`Flat`) is tagged `Tag` by `GlassService` when its map is built. Glass baked into a building's mesh can't break on its own
]]
local Types = require("./Types")

return {
	Tag = "BreakableGlass", --@ CollectionService tag on every breakable pane in a built map (put on by the server; a part can also be tagged by hand)
	Variants = { "glass2" }, --@ MaterialVariants that make a part glass
	Flat = 0.05, --@ Most a pane's thickness may be as a share of its longest side; thicker glass (shaped meshes) stays whole
	Broken = "GlassBroken", --@ Attribute set true on a pane once it's broken
} :: Types.Config
