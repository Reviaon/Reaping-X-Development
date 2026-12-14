--[[@
	**Vault**: launching forward over a log or rock in its way in an arc, still slithering
	- **Launch:** it covers the hop at `launch` studs/s at least, so it shoots over instead of floating at slither speed
	- **Height:** anything up to its body height; the rest comes from `MobService/Defaults.vault`
]]
local MobTypes = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Character/MobTypes")

local vault: MobTypes.Vault = {
	launch = 32, --@ Its pounce slithers at 40, its run at 22
}

return vault
