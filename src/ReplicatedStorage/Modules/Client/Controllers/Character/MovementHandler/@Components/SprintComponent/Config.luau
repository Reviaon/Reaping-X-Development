return {
	Clip = "UniversalSprintAnim", --@ Its pace comes from `Gait/Config.Clips`
	Priority = Enum.AnimationPriority.Action,

	Fov = -15, --@ Degrees added to the camera's field of view while running, eased by `CameraHandler:HoldFov`
	FovRest = 0.08, --@ Seconds stood still before the view opens again with the key still held

	StartFade = 0.12,
	StopFade = 0.22,

	YieldTo = { IsBlocking = true, IsAiming = true }, --@ Any of these ends the sprint
	SuppressedBy = { ComboLocked = true, IsStunned = true, IsSwimming = true, IsClimbing = true }, --@ The sprint stays on but isn't drawn
	RefusedBy = { IsSprinting = true, IsBlocking = true, IsAiming = true, IsCrouching = true },
}
