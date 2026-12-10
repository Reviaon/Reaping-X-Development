local Types = require("../../Types")

local Config: Types.SightConfig = {
	Styles = { --@ Ranged style (`Ranged.Styles`) -> the CursorHandler sheet each phase shows
		Draw = {
			Idle = "idle_ready",
			Unnocked = "idle_unnocked",
			Empty = "empty_quiver",
			Drawing = "drawing",
			Holding = "full_draw",
			Firing = "full_draw",
			Reloading = "reloading",
			Released = "released",
			FollowHits = true, --@ A hit marker rides the cursor instead of staying where the shot was aimed
		},
		Throw = {
			Idle = "idle_throw",
			Drawing = "drawing",
			Holding = "full_draw",
			Firing = "full_draw",
			Released = "released",
		},
	},
}

return Config
