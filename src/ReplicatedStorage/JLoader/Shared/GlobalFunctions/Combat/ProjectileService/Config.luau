local Types = require("./Types")

return {
	Defaults = {
		Speed = 180,
		Gravity = 0.35,
		Range = 400,
		Drag = 0, --@ Share of its speed a shot loses a second, unless its settings give a `drag`; every shot's path, aim line and landing are worked out with it
	},

	Stick = {
		Time = 10,
		Depth = 0.8, --@ Studs the tip sinks in, unless the shot's settings give a `stick_depth`; times the struck surface's own `Depth` (`ProjectileLibrary/Surfaces`)
	},

	Landed = { --@ On the real thing the server leaves where a shot lands, so each client drops its own copy
		Tag = "LandedShot",
		Shot = "ShotId",
	},

	PoolSize = 12,
	Tip = "Tip", --@ Attachment on a projectile at its point, X axis forward, brought back to its edge if it was scaled down since; without one, the middle of its +X face
	TipRotation = CFrame.Angles(0, math.rad(90), 0),

	PassThrough = { HumanoidRootPart = true },
	MaxPasses = 4,

	Bodies = { --@ Shots and the aim pass through anything that doesn't collide (grass, flowers, leaves, water); bodies in this World folder are the exception, hit on every limb
		Folder = "Live",
		Skin = 0.05, --@ Studs past a passed-through body part the next look starts
		Radius = 0, --@ Studs round a shot's path that still catch a body, unless its settings give a `hit_radius`; shots and the aim pass through hit-immune bodies
	},

	Water = { --@ A shot meeting a `Water`-tagged part goes in under its top face instead of sticking to it, glides on slowly, then floats back up and lies on the surface; the server leaves its drop where it comes up (`Sink.Surfacing`)
		Probe = 0.05, --@ Studs under the top face a crossing is checked for water, so a path that leaves the part's bottom still counts
		Keep = 0.15, --@ Share of its speed it keeps as it goes in
		Drag = 2.5, --@ How quickly the water takes the rest; at 0.15 of 250 studs a second it glides about 15 studs on
		Rise = 5, --@ Studs a second squared it is pulled back up; it rises at most Rise / Drag (2) studs a second
		Float = 0.1, --@ Studs under the surface it lies at once it is back up
		MaxTime = 6, --@ Most seconds under before it counts as surfaced
		Turn = 3, --@ How quickly it tips toward the way it is moving, and flat once it floats
		FadeDelay = 8, --@ Seconds a copy floats before it fades, if the server's real drop never replaces it
		FadeTime = 0.8, --@ Seconds the fade takes; it goes back to its pool after
		Ripple = { --@ `Ripples` sheet laid where it went in
			Kind = "Entry",
			Scale = 0.3, --@ Against the sheet's own 14 studs
		},
		Splash = { --@ The swim's own entry visuals, scaled down
			Size = 0.3, --@ WaterSplash's spray, against a body's
			Volume = 0.5, --@ Its sound, against a body's
			Pitch = 1.4, --@ Its sound's speed, so it reads as something small
			Kind = "Shot", --@ `Splashes` kind thrown up
		},
	},

	Glance = { --@ A shot that strikes the retrieval carrier's hull bounces off it (Jae); it can still hit someone after, and lands wherever the bounce takes it
		Bounce = 0.45, --@ Share of its speed into the hull it comes back out with
		Slide = 0.8, --@ Share of its speed along the hull it keeps
		Stray = 10, --@ Most degrees it strays from a clean bounce, about each axis
		Least = 14, --@ Fewest studs a second it leaves the hull at
		Inset = 0.3, --@ Studs off the hull the bounce starts
		Life = 7, --@ Seconds it can fly after
		Most = 4, --@ Bounces before it falls clear of the hull instead
	},

	Skip = { --@ A shot meeting something hard at under that surface's `Skip` angle glances along it instead of sticking
		Speed = 55, --@ Studs a second under which it just sticks
		Most = 2, --@ Times one shot can
		Bounce = 0.3, --@ As in `Glance`
		Slide = 0.42,
		Stray = 5,
		Least = 9,
		Inset = 0.15,
		Life = 7,
		Heavier = 2, --@ Times its gravity after: it no longer flies straight, so it comes down soon and stays easy to find
	},

	Rebound = { --@ A shot whose settings say `rebounds` (a rock) sticks in nothing: it bounces, tumbles and comes to rest on the ground. Harmless once it has struck anything
		Bounce = 0.3, --@ As in `Glance`
		Slide = 0.6,
		Stray = 14,
		Least = 3,
		Inset = 0.1,
		Life = 6,
		Most = 6,
		Heavier = 2, --@ As in `Skip`
		Rest = 12, --@ Studs a second into the ground under which it stops there,
		Floor = 0.7, --@ on ground at least this level (the up share of its normal)
		Recoil = { Share = 0.1, Least = 8, Most = 16, Up = 0.8 }, --@ Off a body: the share of its speed it comes back with, between these many studs a second, and how far up that leans
		Sink = 9, --@ Studs a second it goes down through water at, to lie on the bed
		Bed = 200, --@ Most studs down a bed is looked for
	},

	Tumble = { Turns = 2, Time = 0.5 }, --@ Full turns end over end a shot turned aside makes, and the seconds they take, before it flies point first again

	Chips = { --@ Bits of a struck surface (`Visual/Chips`)
		Most = 90, --@ Alive at once on a client
		Fall = 85, --@ Studs a second squared they are pulled down
		Drag = 1.2, --@ How quickly the air takes their speed
		Reach = 30, --@ Studs under a struck wall the ground they land on is looked for
		Shrink = 0.25, --@ Seconds at the end they shrink away
	},

	Impact = {
		Full = 160, --@ Studs a second into the surface at which an impact is at its fullest
		Least = 0.45, --@ Share of that a gentle one keeps
		Range = 260, --@ Studs from the camera past which one is only heard
		Lift = 0.9, --@ How far debris leans off the surface, against back along the shot's own bounce
	},

	Burn = { --@ A lit arrow (`World/Fire`)
		Back = 0.14, --@ Studs behind the point the flame sits, on the head and not past it
		Step = 1 / 30, --@ Seconds of flight per check for a fire it passes through
		Settle = 4, --@ Seconds one stuck in the world keeps burning
		Lodge = 0.6, --@ Seconds one stuck in a body does, by when that part of them has caught
		Sound = "Environment.Fire.Out", --@ SoundLibrary path as one goes into water; silent until the sound exists
	},
	Whiz = { --@ A shot passing the player's head (`ProjectileLibrary` looks give the sound, reach and pitch)
		Every = 0.05, --@ Fewest seconds between two
		Far = 0.35, --@ Share of its loudness one at the edge of its reach keeps
		Apart = 0.2, --@ Share of the pitch range two in a row are kept apart by
		Fresh = 0.7, --@ Chance the same take isn't used twice running
		Peak = 0.25, --@ Seconds into a take not listed below that it is loudest
		Takes = { --@ By sound id: where it is loudest, and how much louder to play it so every take sounds alike (measured with `Sound.PlaybackLoudness`: 186 against 11)
			[9113167619] = { Peak = 0.29, Gain = 1.1 },
			[9113166993] = { Peak = 0.25, Gain = 13 },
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
