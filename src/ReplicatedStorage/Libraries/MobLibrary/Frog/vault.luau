--[[@
	**Vault**: hopping a root or rock in its way instead of pathing round it
	- **Clip:** the `Leap` clip from its `Leap` keyframe, re-timed so it lands with the root, as its pounce does
	- **Height:** anything up to its body height; the rest comes from `MobService/Defaults.vault`
]]
local MobTypes = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Character/MobTypes")

local vault: MobTypes.Vault = {
	animation = "Leap",
	lift = 0.067, --@ The clip's `Leap` keyframe (the pounce's `windup`)
	land = 0.75, --@ Where the pounce blends back into the run (its `arc.resume`)
}

return vault
