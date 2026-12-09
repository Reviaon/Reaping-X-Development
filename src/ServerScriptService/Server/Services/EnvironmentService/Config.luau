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
} :: Types.Config
