--[[@
	**Creep**: a wolf that spots a player who hasn't spotted it closes in quietly before it attacks
	- **Closing in:** no mark over its head and no heartbeat for the player; the pack spreads round behind them at a walk
	- **Looked at,** it stands dead still and stares back. Held in view for `nerve` seconds, it charges
	- **It breaks into the attack** within `strike` studs, when seen, when hurt, on hearing them close by (`hearing`), or when `patience` runs out; the whole pack goes together
]]
local MobTypes = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Character/MobTypes")

local creep: MobTypes.Creep = {
	strike = 27, --@ Studs from the player one of them attacks from
	speed = 12, --@ Studs/s closing in
	patience = 16, --@ Most seconds they creep before attacking anyway
	nerve = { 0.8, 3.4 }, --@ Seconds one is looked straight at before they charge, rolled for each stare
	view = 32, --@ Degrees off the middle of the player's view that count as looked at
	seen = 65, --@ Studs past which being looked at isn't noticed
	spread = 55, --@ Degrees between wolves round the player, counted from behind them
	forget = 8, --@ Seconds after losing them before they creep up on the same player again
}

return creep
