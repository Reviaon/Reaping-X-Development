return {
	Defaults = {
		Speed = 180,
		Gravity = 0.35,
		Range = 400,
	},

	Stick = {
		Time = 10,
		Depth = 0.8, --@ Studs the tip sinks in, unless the shot's settings give a `stick_depth`
	},

	Landed = { --@ On the real thing the server leaves where a shot lands, so each client drops its own copy
		Tag = "LandedShot",
		Shot = "ShotId",
	},

	PoolSize = 12,
	Tip = "Tip", --@ Attachment on a projectile at its point, X axis forward; without one, the middle of its +X face
	TipRotation = CFrame.Angles(0, math.rad(90), 0),

	PassThrough = { HumanoidRootPart = true },
	MaxPasses = 4,

	Dodge = {
		From = "ProjectileDodgeFrom",
		Until = "ProjectileDodgeUntil",
	},

	Debug = {
		Lifetime = 5,
		Color = Color3.fromRGB(255, 170, 0),
		HitColor = Color3.fromRGB(255, 60, 60),
	},
}
