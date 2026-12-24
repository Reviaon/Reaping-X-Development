return {
	Buffer = 0.18, --@ Seconds a jump pressed too early is remembered; it goes off the moment jumping is allowed again
	Ledge = 0.09, --@ Seconds after walking off an edge a jump still counts as from the ground
	Refused = { IsSwimming = true, IsRagdolled = true, IsStunned = true, IsLandRolling = true, IsDiving = true, IsTackling = true, InPairScene = true, InOpening = true },
}
