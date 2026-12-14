--[[@
	**Vault**: hopping a log, rock or fence in its way mid-run instead of pathing round it
	- **Clip:** the `Leap` clip from its lift-off frame, re-timed so its touchdown lands with the root
	- **Height:** anything up to its body height; the rest comes from `MobService/Defaults.vault`
]]
local MobTypes = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Character/MobTypes")

local vault: MobTypes.Vault = {
	animation = "Leap",
	lift = 0.45, --@ The clip leaves the ground here (the leap grab's `delay`)
	land = 1.0, --@ The clip's touchdown
}

return vault
