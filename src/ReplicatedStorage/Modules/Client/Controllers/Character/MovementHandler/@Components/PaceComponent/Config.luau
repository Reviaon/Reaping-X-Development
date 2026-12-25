local Types = require("./Types")

return {
	Step = "Pace", --@ Render step the walk is shaped from, right after the keys are read
	Wish = "MoveWish", --@ Controller key holding the direction the keys ask for (a flat unit vector, or zero). `MoveDirection` is where the body is really going, so a move that must obey the keys at once (dash, tackle) reads this
	Goal = "GoalSpeed", --@ Controller key PropertiesHandler leaves the wanted walk speed in

	Ground = { --@ Studs/s². The top speeds aren't touched, only how the body gets to them
		Start = 90, --@ Speeding up. With `Kick`, a walk is at full pace in 0.08 s and a sprint in 0.27 s
		Kick = 1, --@ How much harder the first step pushes than the last; 0 is even
		Turn = 340, --@ Bending the path or going back on it. At a sprint it keeps up with a camera turning 550° a second
		Brake = 230, --@ Coming to a stop: a walk in 0.04 s, a sprint in 0.15 s and 2.7 studs
	},

	Air = { --@ A jump keeps the run it left with, and still steers
		Start = 60,
		Kick = 1,
		Turn = 150,
		Brake = 45,
	},

	Snap = { --@ Statuses whose speed takes hold at once, so spacing in a fight is as it was
		IsAttacking = true,
		IsBlocking = true,
		ComboLocked = true,
		GuardBroken = true,
		IsStunned = true,
		IsPushing = true,
		IsSprintPushing = true,
		IsCarrying = true,
		IsGettingUp = true,
	},

	Yield = { --@ Statuses under which something else moves the body
		IsSwimming = true,
		IsClimbing = true,
		IsRagdolled = true,
		IsTackling = true,
		IsSliding = true,
		IsLandRolling = true,
		IsEngulfed = true,
		InPairScene = true,
		InOpening = true,
	},

	Still = 0.05, --@ Studs/s under which the body counts as stopped

	Blocked = { --@ Running into a wall gives the speed up, so turning off it starts from what is really left
		Share = 0.4, --@ Share of the asked speed under which the way is blocked
		Least = 6, --@ Studs/s asked for before it is checked
		After = 0.12, --@ Seconds it must last, so a kerb or a step up doesn't count
	},
} :: Types.Config
