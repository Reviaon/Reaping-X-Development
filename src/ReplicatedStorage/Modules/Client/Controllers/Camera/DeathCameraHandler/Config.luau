local Types = require("./Types")

return {
	Pull = { --@ On death the camera lets go and pulls a little away from the body, still watching it, then hovers there until the respawn (`CorpseLibrary.RespawnTime`)
		Distance = 16, --@ Studs it moves further out along the line it was already looking down (halved from 32, Jae)
		Lift = 6, --@ Studs it rises over the same time
		Time = 3, --@ Seconds to get there, easing out
		Fov = -6, --@ Degrees the view narrows by over that time
	},
	Hover = { --@ Once there it hangs over the body, never perfectly still
		Drift = 0.6, --@ Studs it wanders
		Rate = 0.25, --@ How quickly it wanders (noise per second)
	},
	Blur = { --@ The world blurs as it pulls away
		Size = 8, --@ BlurEffect size at full (lowered from 18, Jae)
		Time = 2.5, --@ Seconds to blur in
		Out = 0.6, --@ Seconds to clear on respawn
	},
} :: Types.Config
