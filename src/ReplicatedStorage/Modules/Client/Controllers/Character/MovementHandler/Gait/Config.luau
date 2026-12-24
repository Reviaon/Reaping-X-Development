local Types = require("./Types")

return {
	Scope = "Gait",

	Keep = 0.35, --@ Seconds a stride's place is remembered, so the next clip steps in where the last left off

	Sides = { --@ Degrees off straight ahead that the sideways clips cover; the rest is forward or backward with the body turned to it
		From = 62,
		To = 118,
		Stick = 8, --@ Degrees past a border before the clip changes, so a heading on it doesn't flicker
	},

	Body = { --@ On a diagonal the body turns toward where it is going and the head stays on the camera, instead of the feet crabbing sideways
		Share = 0.8,
		Most = 45, --@ Degrees
	},

	Clips = { --@ `Phase`: share of the clip where the left foot is furthest behind (or, sideways, the feet furthest apart), so any two line up. `Rate`: its pace, 1 if left out; the weight of the game rests on it, so keep it slow. A new walk needs a line here
		WalkForward = { Phase = 0 },
		WalkBackward = { Phase = 0 },
		WalkLeft = { Phase = 0 },
		WalkRight = { Phase = 0 },

		CrouchForwardWalk = { Phase = 0.3 },
		CrouchBackwardWalk = { Phase = 0.67 },
		CrouchLeftWalk = { Phase = 0.27 },
		CrouchRightWalk = { Phase = 0.27 },

		UniversalSprintAnim = { Phase = 0.75, Rate = 1.25 },
	},
} :: Types.Config
