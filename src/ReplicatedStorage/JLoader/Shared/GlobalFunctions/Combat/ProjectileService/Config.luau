local Types = require("./Types")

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

	Bodies = { --@ Shots and the aim pass through anything that doesn't collide (grass, flowers, leaves, water); bodies in this World folder are the exception, hit on every limb
		Folder = "Live",
		Skin = 0.05, --@ Studs past a passed-through body part the next look starts
		Radius = 0, --@ Studs round a shot's path that still catch a body, unless its settings give a `hit_radius`; shots and the aim pass through hit-immune bodies
	},

	Water = { --@ A shot meeting a `Water`-tagged part goes in under its top face instead of sticking to it, then sinks and fades
		Probe = 0.05, --@ Studs under the top face a crossing is checked for water, so a path that leaves the part's bottom still counts
		Keep = 0.25, --@ Share of its speed it keeps as it goes in
		Drag = 6, --@ How quickly the water takes the rest; at 0.25 of 180 studs a second it slides about 7 studs on
		SinkSpeed = 3, --@ Studs a second it settles downward
		Turn = 3, --@ How quickly it tips toward the way it is moving
		FadeDelay = 0.5, --@ Seconds under before it starts to fade
		FadeTime = 0.8, --@ Seconds the fade takes; it goes back to its pool after
		Ripple = { --@ `Ripples` sheet laid where it went in
			Kind = "Entry",
			Scale = 0.3, --@ Against the sheet's own 14 studs
		},
		Splash = { --@ The swim's own entry visuals, scaled down
			Size = 0.3, --@ WaterSplash's spray, against a body's
			Volume = 0.5, --@ Its sound, against a body's
			Pitch = 1.4, --@ Its sound's speed, so it reads as something small
			DropletScale = 0.3, --@ DiveSplash's droplets, against a full dive's
			Carry = 0.03, --@ Share of the shot's level speed the droplets are thrown along
		},
	},

	Dodge = {
		From = "ProjectileDodgeFrom",
		Until = "ProjectileDodgeUntil",
	},

	Debug = {
		Lifetime = 5,
		Color = Color3.fromRGB(255, 170, 0),
		HitColor = Color3.fromRGB(255, 60, 60),
	},
} :: Types.Config
