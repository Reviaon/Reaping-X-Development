--[[@
	**Sword**: the Sword's swings and hits
	- **Found by:** `Weapons.Sword.Whiff` / `Weapons.Sword.Hit`
	- **By attack:** each of the 4 attacks plays its numbered whiff; hits 1–3 match, and attack 4's hit wraps round to hit 1
]]
local SoundTypes = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Effects/SoundTypes")

local Sword: SoundTypes.Group = {
	Whiff = { Ids = { 99175132247514, 112008350063521, 118430628237350, 80739818060377 }, Volume = 0.4 }, --@ Sword whif 1–4
	Hit = { Ids = { 113745886340364, 73797068919876, 95950066332279 } }, --@ Swrd hit 1–3
}

return Sword
