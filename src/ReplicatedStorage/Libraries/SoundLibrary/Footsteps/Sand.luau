--[[@
	**Sand footsteps**: a player's steps on sand
	- **Found by:** `Footsteps.Sand.Walk` / `Footsteps.Sand.Run`
	- **Random:** each step picks a variant at random, never the one just played (`Cycle = true` on an entry brings numbered order back)
	- **StartAt / Trim:** skip each file's near-silent lead-in less 10 ms, so the impact sounds on the frame the foot lands; the walks differ (1 starts at once, 2 after 0.09 s, 3 after 0.045 s)
	- **Pitch:** each step's PlaybackSpeed strays up to 8% either way at random, so repeats don't sound identical
]]
local SoundTypes = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Effects/SoundTypes")

local Sand: SoundTypes.Group = {
	Walk = { Ids = { 107556603188025, 114408608098561, 123896971779903 }, Trim = { [114408608098561] = 0.08, [123896971779903] = 0.035 }, Pitch = 0.08 }, --@ Sand walk 1–3
	Run = { Ids = { 136994393201920, 88278911814626, 117147905052890 }, StartAt = 0.045, Pitch = 0.08 }, --@ Sand run 1–3
}

return Sand
