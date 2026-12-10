return {
	Scope = "Posture",
	Fade = 0.25, --@ Seconds the outgoing posture's clips blend into the incoming one's on a handover
	Postures = { --@ Only one plays at a time: the latest held wins, and letting go hands back to one still held
		Sprint = "SprintComponent",
		Crouch = "CrouchComponent",
		Slide = "SlideComponent",
	},
	Slide = { --@ Crouching out of a sprint at speed slides instead; the slide counts as the crouch until it stands up
		Name = "Slide",
		From = "Sprint",
		Into = "Crouch",
		Fade = 0.12, --@ Seconds the sprint blends into the slide's windup
		CarryOn = { Jump = true, Speed = true, Time = true, Air = true }, --@ Slide endings that keep running while the player still moves: the sprint carries on, C or Shift held or not, until the movement keys let go
	},
}
