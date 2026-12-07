return {
	Scope = "Posture",
	Fade = 0.25, --@ Seconds the outgoing posture's clips blend into the incoming one's on a handover
	Postures = { --@ Only one plays at a time: the latest held wins, and letting go hands back to one still held
		Sprint = "SprintComponent",
		Crouch = "CrouchComponent",
	},
}
