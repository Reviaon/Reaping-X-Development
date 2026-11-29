--[[@
	**Grass footsteps**: a player's steps on grass
	- **Found by:** `Footsteps.Grass.Walk` / `Footsteps.Grass.Run`
	- **Random:** each step picks a variant at random, never the one just played (`Cycle = true` on an entry brings numbered order back)
	- **StartAt:** skips each file's near-silent lead-in (~0.055 s walk, ~0.06 s run) less 10 ms, so the impact sounds on the frame the foot lands
	- **Pitch:** each step's PlaybackSpeed strays up to 8% either way at random, so repeats don't sound identical
]]
local SoundTypes = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Effects/SoundTypes")

local Grass: SoundTypes.Group = {
	Walk = { Ids = { 92244985083848, 100614719075040, 91846989954708, 70865822950247 }, StartAt = 0.045, Pitch = 0.08 }, --@ Grass walk 1–4
	Run = { Ids = { 84395979548185, 76765713944619, 99435215266538, 129158033908717 }, StartAt = 0.05, Pitch = 0.08 }, --@ Grass run 1–4
}

return Grass
