local Types = require("./Types")

local Config: Types.Config = {
	Credit = 10, --@ Seconds after a player's last hit that a death is still theirs, whatever finished it (a fall, the border, a mob)
	Killing = 0.35, --@ Seconds between that hit and the death for the hit itself to count as the killing blow, so its weapon and head shot are named
	Named = { --@ Whose deaths are announced by name; the rest only strike the cursor
		Player = true,
		Dummy = true,
		Mob = false,
	},
	MobAttribute = "Mob", --@ Attribute MobService puts on a mob's model
}

return Config
