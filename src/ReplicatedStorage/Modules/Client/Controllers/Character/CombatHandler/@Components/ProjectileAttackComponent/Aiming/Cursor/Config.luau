local Types = require("../../Types")

local Config: Types.SightConfig = {
	Styles = { --@ Ranged style (`Ranged.Styles`) -> the CursorHandler sight it shows
		Draw = {
			Sight = "Bow",
			FollowHits = true, --@ A hit marker rides the cursor instead of staying where the shot was aimed
		},
		Throw = {
			Sight = "Throw",
		},
	},
	Steady = { IsCrouching = true }, --@ Statuses that steady the shot, which draws the sight in tighter
}

return Config
