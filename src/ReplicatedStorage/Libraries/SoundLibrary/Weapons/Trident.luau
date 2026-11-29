--[[@
	**Trident**: the Trident's swings and hits
	- **Found by:** `Weapons.Trident.Whiff` / `Weapons.Trident.Hit`
	- **By attack:** each of the 3 attacks plays the whiff and hit with its number
	- **Trim:** hit 3 is silent for its first 0.28 s, so it starts at 0.25
]]
local SoundTypes = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Effects/SoundTypes")

local Trident: SoundTypes.Group = {
	Whiff = { Ids = { 75148280502839, 81047727944831, 101332060569890 }, Volume = 0.4 }, --@ Trident whiff 1–3
	Hit = { Ids = { 96948560918322, 121540313847599, 90474810062391 }, Trim = { [90474810062391] = 0.25 } }, --@ Trident hit 1–3
}

return Trident
