return {
	HeavyAirtime = 3, --@ Seconds in the air a morph lands heavy from; anyone else does from any fall that hurts (`FallLibrary`)
	MinJumpShare = 0.25, --@ Share of a full jump's airtime a fall needs before it counts as a landing

	FadeTime = 0.1,

	FadeOut = 0.25,

	Dip = { --@ The camera gives under a landing and comes back up, by how hard it was
		From = 35, --@ Studs/s of fall under which it doesn't; a standing jump lands at 52
		To = 120, --@ Studs/s that gives all of it
		Studs = 0.9,
	},

	Walking = {Weight = 0.6, Hold = 0.2, Fade = 0.3},
	Sprinting = {Weight = 0.35, Hold = 0.25, Fade = 0.3},
	
	SprintStatus = "IsSprinting",
	SkipStatuses = {"IsRagdolled", "IsStunned", "IsDiving", "IsTackling", "IsLandRolling"},

	Light = {
		Animation = "UniversalLightLand",
		Priority = Enum.AnimationPriority.Action2,
		Speed = 1,
	},

	Heavy = {
		Animation = "UniversalHeavyLand",
		Priority = Enum.AnimationPriority.Action2,
		Speed = 1,
		Status = "IsLanding",
		StatusFallback = 1,
		Shake = "HeavyLand", --@ ShakeLibrary shape played on touchdown
	},
}
