--[[@
	**Stone footsteps**: a player's steps on stone
	- **Found by:** `Footsteps.Stone.Walk` / `Footsteps.Stone.Run`
	- **Random:** each step picks a variant at random, never the one just played (`Cycle = true` brings numbered order back); the ground kinds without their own sounds use these too
	- **StartAt / Trim:** skip each file's near-silent lead-in less 10 ms, so the impact sounds on the frame the foot lands; the walks differ (1 after 0.02 s, 2 after 0.07 s, 3 after 0.08 s)
	- **Pitch:** each step's PlaybackSpeed strays up to 8% either way at random, so repeats don't sound identical
]]
local SoundTypes = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Effects/SoundTypes")

local Stone: SoundTypes.Group = {
	Walk = { Ids = { 113105407221699, 92550853445414, 96607065982950 }, Trim = { [113105407221699] = 0.01, [92550853445414] = 0.06, [96607065982950] = 0.07 }, Pitch = 0.08 }, --@ Stone walk 1–3
	Run = { Ids = { 73236835838353, 138950047335682, 129389175057696 }, StartAt = 0.045, Pitch = 0.08 }, --@ Stone run, Stone run 2(1), Stone run 3
}

return Stone
