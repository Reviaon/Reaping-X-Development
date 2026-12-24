--[[@
	**Voice**: a player talking on voice chat
	- **Measured by the speaker's own client** (`VoiceHandler`), since the server can't hear a microphone; it sends a loudness and never any sound
	- **Placed by the server**, at the speaker's own character
]]
local Types = require("../Types")

local voice: Types.Kind = {
	Kept = 2.5, --@ Seconds after the last word it can still be heard; longer than the slowest mob brain tick (`MobService.Settings.Tiers`)
	Every = 0.2, --@ Fewest seconds between the reports the server takes from one player
}

return voice
