--[[@
	**Staff**: the Staff's swings and hits
	- **Found by:** `Weapons.Staff.Whiff` / `Weapons.Staff.Hit`
	- **By attack:** each of the 5 attacks plays the whiff and hit with its number (`Numbers`); there's no whiff 3, so attack 3 wraps round to whiff 4
]]
local SoundTypes = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Effects/SoundTypes")

local Staff: SoundTypes.Group = {
	Whiff = { Ids = { 75583366070580, 105262310313618, 123033746334881, 97934187353323 }, Numbers = { 1, 2, 4, 5 }, Volume = 0.4 }, --@ Staff whiff 1, 2, 4, 5
	Hit = { Ids = { 119601341112165, 131890314338340, 125160115082892, 82613512426218, 78582841799169 } }, --@ Staff hit 1–5
}

return Staff
