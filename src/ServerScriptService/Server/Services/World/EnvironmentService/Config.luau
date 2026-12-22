local Types = require("./Types")

return {
	StartingArena = nil, --@ Arena a fresh server builds, a module in `EnvironmentLibrary/Arenas`; nil waits for one to be started
	Poll = 1, --@ Seconds between checks for the time of day changing
	WeatherPoll = 0.25, --@ Seconds between checks for a weather ending or the next roll

	Live = { "World", "Live" }, --@ Under Workspace; characters checked for open sky while a weather has a `Body`
	Shelter = { "World", "Map" }, --@ Under Workspace; what counts as cover overhead (with Terrain)
	ShelterReach = 250, --@ Studs looked straight up from the head for cover
	ExposurePoll = 0.5, --@ Seconds between open-sky checks
	StatusSource = "Weather", --@ StatusService source, so each check refreshes one entry
	Linger = 1.5, --@ Seconds the status outlasts the last check that found open sky
	TrampleTag = "WindGrass", --@ CollectionService tag on grass that characters walking over it flatten; the rules (speed, being on the tuft) are `EnvironmentLibrary.Trample`
	TrampleCell = 16, --@ Studs per grid cell the tufts are filed in
	TramplePoll = 0.1, --@ Seconds between checks of who is walking over grass
	TrampleRefresh = 2, --@ Seconds before a flattened tuft can be stamped again, so a runner doesn't resend it every check
	TramplePlayers = true, --@ Only players' characters flatten grass, not mobs
	GrassReach = 8, --@ Most studs from a tuft's base its footprint can reach, so cover lookups only search nearby cells (the Forest's clumps are 7-10 studs across)
	BushTag = "WindFoliage", --@ CollectionService tag on bushes and flowers; with the grass, what `Plants` finds
	Bush = { Tall = 5, Wide = 26 }, --@ Studs: least height and most width of one that counts as a bush, so flat flowers and whole hedges don't
	WaterTag = "Water", --@ CollectionService tag on water surfaces; strikes land on them though they don't collide, and play the water strike
	StrikeHeight = 400, --@ Studs above a strike's target its ray starts; it searches twice that far down
	MapRoot = { "World", "Map" }, --@ Under Workspace; where MapService builds the arena's map (an arena's `Habitat` zones are found in it)
	MapLoaded = "Map", --@ Workspace attribute MapService sets to the map's name once it is fully built; nothing is let go before
	WildlifePoll = 1, --@ Seconds between checks of which wildlife the arena, time of day and weather call for
	WildlifeIgnore = { { "World", "Live" }, { "World", "Visuals" } }, --@ Under Workspace; what the wildlife's rays pass through
} :: Types.Config
