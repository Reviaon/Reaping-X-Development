--[[@
	**Rock**: a rock thrown, striking someone, and knocking against the world
	- **Found by:** `Weapons.Rock.<Name>`
	- **The throw** is the fists' own (`Weapons.Melee.Whiff`), so a change there changes both
	- **Hit** is a dull thud on flesh and bone: no ring, nothing metal in it (Jae)
	- **Impact:** keyed by what it struck, each a dry single knock of stone on it
	- **The files** are from Pro Sound Effects
]]
local SoundTypes = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Effects/SoundTypes")

local Melee = require("./Melee")

local Rock: SoundTypes.Group = {
	Whiff = Melee.Whiff,
	Hit = { Ids = { 9113518286, 9113518281, 9113510005, 9113510003, 9113510153 }, Volume = 0.9, Pitch = 0.06 },

	Impact = {
		Rock = { Ids = { 9118607821, 9118623491, 9118628772, 9118608006, 9118608412 }, Volume = 0.5 }, --@ Stone on stone
		Sand = { Ids = { 9118597103, 9118597462, 9118597467, 9118598279 }, Volume = 0.45 }, --@ Stone on dirt
		Wood = { Ids = { 9120885460, 9120885468, 9120885640, 9126267607 }, Volume = 0.6 }, --@ Stone on a log
	} :: SoundTypes.Group,
}

return Rock
