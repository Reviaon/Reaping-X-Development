return {
	Buffer = 0.18, --@ Seconds a jump pressed too early is remembered; it goes off the moment jumping is allowed again
	Ledge = 0.09, --@ Seconds after walking off an edge a jump still counts as from the ground
	Refused = { IsSwimming = true, IsClimbing = true, IsRagdolled = true, IsStunned = true, IsLandRolling = true, IsDiving = true, IsTackling = true, InPairScene = true, InOpening = true },
	Unheard = { "IsClimbing", "JumpSpent" }, --@ A press under these belongs to the climb: it is not kept for later
}
