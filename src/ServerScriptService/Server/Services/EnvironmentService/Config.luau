local Types = require("./Types")

return {
	StartingArena = nil, --@ Arena a fresh server builds, a module in `EnvironmentLibrary/Arenas`; nil waits for one to be started
	Poll = 1, --@ Seconds between checks for the time of day changing
} :: Types.Config
