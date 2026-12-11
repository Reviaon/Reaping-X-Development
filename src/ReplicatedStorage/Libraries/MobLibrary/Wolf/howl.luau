--[[@
	**Howl**: now and then a wolf with nothing to hunt howls, so players nearby know a pack is close
	- **When:** no target, not feeding, a player within `range`, its own `cooldown` up, and no wolf within `pack` studs howled in the last `quiet` seconds
	- **Call:** stops where it stands and plays `animation`; the screech's sound and visual go off on the howl's call frame
	- **Passive:** no shake, and it calls no other wolf; a player noticed mid-howl cuts it short
]]
local MobTypes = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Character/MobTypes")

local howl: MobTypes.Howl = {
	animation = "Howl",
	visual = "Howl", --@ WolfVisuals timeline: the screech's visual on the howl's call frame
	cooldown = { 40, 80 }, --@ Seconds between one wolf's howls, rolled each time; the first is rolled the same from spawn
	range = 200, --@ Studs a player must be within for it to howl; the howl is heard about as far (SoundLibrary Mobs.Wolf.Howl)
	pack = 120, --@ Studs: a wolf this close that howled recently keeps it quiet, so a pack howls one at a time
	quiet = 20, --@ Seconds a howl keeps wolves within `pack` quiet; one kept quiet rolls its `cooldown` again
}

return howl
