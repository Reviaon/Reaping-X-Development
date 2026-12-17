local Types = require("./Types")

return {
	Source = { "Maps", "Arenas" }, --@ Under ServerStorage; one folder per arena map, kept untouched as the master copy
	Target = { "World", "Map" }, --@ Under Workspace; where a built map goes
	CellSize = 512, --@ Studs per side of a chunk; chunks build nearest the focus first
	StepTime = 0.008, --@ Seconds of work per server frame before the builder yields
	FocusAttribute = "Focus", --@ Vector3 attribute on a map folder: where building starts (else its anchor, else its centre)
	LoadedAttribute = "Map", --@ Workspace attribute naming the fully built map; unset while one builds

	Slot = "Forest Arena", --@ Map whose anchor marks where every map is built
	Anchor = { "Main", "Platforms", "Platform" }, --@ Inside a map: the model lined up with the slot's (flat; each map keeps its height)
	Stand = "SpawnPosition", --@ Part on a platform giving a stand's X/Z and facing; players stand on the platform's top under it
	Apart = 3, --@ Studs along the ground within which two stands are one spot: the later is dropped with a warning, so a duplicated platform never puts two players in one place
	First = { "Main", "Platforms" }, --@ Inside a map: built before everything else; each model or part in it is one platform
	OrderAttribute = "Order", --@ Number attribute on a platform setting its place in the stand order (else by X, then Z)
	RingRadius = 3, --@ Studs from a stand's point where players past one per platform are spread; keep it on the flat top (3.5 on the pillars)
	RingSlots = 6, --@ Spots on that ring; a second ring sits between them, half a step round
} :: Types.Config
