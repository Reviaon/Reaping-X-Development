local Types = require("./Types")

return {
	StartingArena = "Forest", --@ Arena a fresh server opens in, a module in `EnvironmentLibrary/Arenas`
	Poll = 1, --@ Seconds between checks for the time of day changing
} :: Types.Config
