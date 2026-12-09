local Types = require("./Types")

return {
	Enabled = true, --@ Test mode on a fresh server; turn off for live matches
	Attribute = "TestMode", --@ Workspace attribute every client can read
	StreamTimeout = 5, --@ Seconds to wait for a player's client to stream in the platform before moving them
	Settle = 1.5, --@ Seconds a held player stays anchored after being placed, so the platform reaches their client
} :: Types.Config
