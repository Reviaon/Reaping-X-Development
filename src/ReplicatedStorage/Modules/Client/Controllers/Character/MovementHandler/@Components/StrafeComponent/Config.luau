local Types = require("./Types")

return {
	Sets = { --@ The first whose `Status` is held plays; the last has none. A new stance is one more line, with its clips in `Gait/Config.Clips`
		{ Status = "IsCrouching", Clips = {
			Forward = "CrouchForwardWalk",
			Backward = "CrouchBackwardWalk",
			Left = "CrouchLeftWalk",
			Right = "CrouchRightWalk",
		} },
		{ Clips = {
			Forward = "WalkForward",
			Backward = "WalkBackward",
			Left = "WalkLeft",
			Right = "WalkRight",
		} },
	},

	Fade = 0.16, --@ Seconds one walk blends into the next; short, because they step in time
	Stop = 0.2, --@ Seconds the walk blends out on standing still

	Off = { IsSwimming = true, IsClimbing = true, InPairScene = true, IsRagdolled = true, IsSliding = true }, --@ Any of these and nothing walks
	Lifted = { [Enum.HumanoidStateType.Climbing] = true }, --@ Nor in these: a ladder has the climb clip

	Square = { --@ Any of these and the body stays square to the camera instead of turning to a diagonal, so an aim or a swing points where it did
		IsAiming = true,
		IsAttacking = true,
		IsBlocking = true,
		IsCarrying = true,
		IsPushing = true,
		IsSprintPushing = true,
		IsDiving = true,
		IsSliding = true,
		IsTackling = true,
	},
} :: Types.Config
