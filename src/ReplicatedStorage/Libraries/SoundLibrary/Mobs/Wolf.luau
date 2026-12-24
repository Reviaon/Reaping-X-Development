--[[@
	**Wolf**: the wolf mob's own sounds, keyed like its `MobLibrary` entry
	- **Found by:** `Mobs.Wolf.<Name>`
	- **Walk / Run:** paw steps per gait, a random variant each step, never the one just played (`Cycle = true` brings numbered order back), its pitch strayed up to 8% either way (`Pitch`)
	- **Bite:** the bite combo, one per bite in order (cued per clip with `Number` in `AnimationVisualsHandler/Config.Sounds`)
	- **Mangle:** looped while the wolf claws a victim pinned on the ground (the maul's `ClawingBitingCombo`)
	- **Shake:** a grabbed victim shaken in the jaws, on `M1s_Grab n throw` inside the grab scene only
	- **Lips / LookAround:** the idle actions (tongue lick, head turn); not cued on a clip yet
	- **Dash:** a random take per dash, on each dash clip's takeoff
	- **Eat:** looped from the moment `EatingLoop` starts (feeding or gnawing) until it stops
	- **Screech:** from the screech's visual (its `Begin` frame), faded out as the clip ends
	- **Growl:** low and steady while it stares somebody down (`MobPoseHandler/Growl`), cut off as it moves
	- **Howl:** the screech's sound, carried further, from the howl's visual, faded out as the clip ends
]]
local SoundTypes = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Effects/SoundTypes")

local Wolf: SoundTypes.Group = {
	Walk = { Ids = { 108995920947788, 90691444212972, 92271935423896, 102703608039386 }, Pitch = 0.08 }, --@ Wolf walk 1–4
	Run = { Ids = { 94184701491677, 123878694046966, 138653561396800 }, Pitch = 0.08 }, --@ Wolf run 1–3
	Bite = { Ids = { 103208483695261, 129032071099982, 126821717350145, 126453918406878 } }, --@ Wolf m1, Wolf m2 miss, Wolf m3 miss, wolf m4
	Mangle = { Ids = { 112893789934249 }, Looped = true }, --@ Wolf Mangle -- 74715653479313
	Lips = { Ids = { 119065561119298 } }, --@ Wolf lips
	LookAround = { Ids = { 73229980015267 } }, --@ Wolf look around
	Shake = { Ids = { 74715653479313 } }, --@ Wolf shake -- 119728916708731
	Dash = { Ids = { 90913329057796, 103602610466447, 72942236665861 } }, --@ Dash 1–3, a random one per dash
	Eat = { Ids = { 94479769626405 }, Looped = true }, --@ Wolf eating, looped while it eats or gnaws
	Screech = { Ids = { 124748827098090 } }, --@ Wolf screech, the low-health rally
	Growl = { Ids = { 9120788178, 9120789029, 9120789312 }, Pitch = 0.05, RollOffMaxDistance = 90 }, --@ Pro Sound Effects: Wolf Growl 2, Wolf Growls 2, Wolf Growls 4
	Howl = { Ids = { 124748827098090 }, RollOffMaxDistance = 200 }, --@ The screech's sound for the passive howl, heard out to the howl's `range`
}

return Wolf
