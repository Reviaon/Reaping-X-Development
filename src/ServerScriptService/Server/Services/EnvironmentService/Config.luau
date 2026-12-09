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
	TrampleTag = "WindGrass", --@ CollectionService tag on grass that running characters flatten
	TrampleSpeed = 18, --@ Studs a second along the ground a character must move to flatten grass; walking (10) and crouching leave none, sprinting (30) does
	TrampleRadius = 4, --@ Studs from the feet to a tuft's base within which it's flattened
	TrampleHeight = 4, --@ Studs above or below the feet a tuft's base may be
	TrampleCell = 16, --@ Studs per grid cell the tufts are filed in
	TramplePoll = 0.1, --@ Seconds between checks of who is running through grass
	TrampleRefresh = 2, --@ Seconds before a flattened tuft can be stamped again, so a runner doesn't resend it every check
	TramplePlayers = true, --@ Only players' characters flatten grass, not mobs
	WaterTag = "Water", --@ CollectionService tag on water surfaces; strikes land on them though they don't collide, and play the water strike
	StrikeHeight = 400, --@ Studs above a strike's target its ray starts; it searches twice that far down
} :: Types.Config
