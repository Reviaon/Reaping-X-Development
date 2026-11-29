--[[@
	**Spear**: the Spear's thrusts and hits
	- **Found by:** `Weapons.Spear.Whiff` / `Weapons.Spear.Hit`
	- **By attack:** each of the 3 thrusts plays the whiff and hit with its number
]]
local SoundTypes = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Effects/SoundTypes")

local Spear: SoundTypes.Group = {
	Whiff = { Ids = { 125219767724970, 130878163724394, 117408413678009 }, Volume = 0.4 }, --@ Spear whif 1–3
	Hit = { Ids = { 130223194517149, 94419260417105, 123378024454349 } }, --@ Spr hit 1–3
}

return Spear
