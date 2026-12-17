local Types = require("./Types")

return {
	Model = { "Storage", "Models", "RetrievalHelicopter" }, --@ Under ReplicatedStorage: Jae's helicopter (place-only)
	Folder = { "World", "Visuals" }, --@ Under Workspace: where flights and lifted bodies are put
	Names = { --@ The pieces of the model, by name
		Main = "MainRoto", --@ Spun about the helicopter's up
		Tail = "TailRoto", --@ Spun about its thinnest side
		Stretcher = "BodyStrectcher", --@ Lowered on a cable from where it is stowed
		Canopy = "ClearCanopy", --@ A part at the front, so the nose is known
		Sound = "HelicopterIdleSfx",
	},

	Spin = { Main = 28, Tail = 80 }, --@ Radians a second the rotors turn, always, from the moment it appears

	Tilt = { --@ It leans with its acceleration like a real one: nose down speeding up, nose up flaring to stop, banked into sideways drift
		Pitch = 0.02, --@ Radians per stud/s/s along its nose
		Roll = 0.03, --@ Radians per stud/s/s across it
		Max = math.rad(20),
		Sample = 0.2, --@ Seconds either side its path is read at to find the acceleration
		Still = 2, --@ Studs a second along the ground under which it holds its hover heading
		Turn = 14, --@ Studs a second along the ground from which its nose follows where it is going; in between it swings round
	},

	Path = { --@ Never a straight line: it sweeps in on a curve to one side and crabs into the hover, then lifts off before curving away (sides seeded per flight)
		In = NumberRange.new(0.16, 0.3), --@ Share of the approach's length it swings out to one side
		Out = NumberRange.new(0.14, 0.28), --@ The same for the way out
		Ease = 0.15, --@ Share of the approach still ahead at the last bend, so it comes into the hover from a slight angle
		Settle = 0.55, --@ Share of the drop it still has at that bend; it sinks the rest of the way into the hover
		Lift = 0.3, --@ Share of the climb out it rises almost straight up before pulling away
		Emerge = 0.5, --@ Share of its average speed it is doing as it comes out of the border; it picks up speed, then slows into the hover
		Vanish = 0.6, --@ The same as it goes back through on the way out, after lifting off from a standstill
	},

	Wobble = { --@ Hovering is never perfect: it drifts and corrects, steadying itself while the stretcher is down
		Flight = 1.4, --@ Studs it wanders while flying in and out
		Bumps = 0.18, --@ Studs of quick, small turbulence on top, all the time
		BumpRate = 0.9, --@ How quickly the bumps come (noise per second)
		Arrive = 3, --@ Studs it wanders as it comes to a stop over the body
		Steady = 1.2, --@ While it lowers, loads and raises the stretcher (the gust corrections in `Hold` keep it moving on top)
		Loaded = 1.6, --@ Once the body is aboard and it gets ready to leave
		Rate = 0.3, --@ How quickly the drift wanders (noise per second)
		Vertical = 0.45, --@ Share of the drift that is up and down
		Yaw = math.rad(4), --@ How far it swings its nose either way
		Blend = 2, --@ Seconds the drift fades in before arriving and out after leaving
	},

	Hold = { --@ Holding a hover is constant work (Jae: never perfectly still): gusts push it off its spot and it pulls itself back, overshooting a little before settling, the whole time it hovers; it leans into every correction through `Tilt`
		Every = NumberRange.new(1.6, 3.2), --@ Seconds between gusts (seeded per flight, so every client sees the same)
		Push = NumberRange.new(0.8, 1.5), --@ Studs a gust pushes it off before it is caught (with a few overlapping, about 2 at most)
		Vertical = 0.35, --@ Share of a push that can be up or down
		Catch = 1.4, --@ How quickly a push builds and is caught (furthest off about 1.6 s after the gust); higher is snappier and leans harder (about 7° at most now)
		Overshoot = 0.5, --@ How far it swings past its spot coming back (radians a second of the swing); 0 for none
		Life = 9, --@ Seconds after which a gust is no longer felt
		Blend = 2, --@ Seconds it fades in arriving and out leaving
	},

	Sway = { --@ The airframe rocks under the rotor on its own while it hovers, on top of the lean from its corrections
		Pitch = math.rad(1.2), --@ Most nose up or down
		Roll = math.rad(1.8), --@ Most side to side
		Rate = 0.4, --@ How quickly it rocks (noise per second)
	},

	Cable = { --@ The winch line from the stretcher's stowed spot to the stretcher
		Width = 0.25, --@ Studs; thinner disappears past about 40 studs
		Color = Color3.fromRGB(40, 40, 44),
		Shown = 0.3, --@ Studs out before the line is drawn
		Swing = 0.04, --@ Studs the stretcher trails per stud/s/s the helicopter accelerates, per stud of line out (a pendulum lag)
		MaxSwing = 3,
		Pin = 3, --@ Studs of cable before fully out over which the stretcher settles onto its spot on the ground; there it stays put while the helicopter moves about above it, the cable leaning
		Rest = -0.25, --@ Studs from the body's middle to the stretcher's middle once it is down
	},

	Body = { --@ The body is lifted on a local copy on every client, exactly as it lay (its ragdoll pose held, Jae)
		Load = 0.9, --@ Seconds it takes to be lifted onto the stretcher, from the moment the stretcher is down
		Lay = 1.1, --@ Studs above the stretcher's middle the torso's middle ends up
	},

	Wash = { --@ The rotor wash pushes grass, bushes and leaves outward under it (`GlobalFunctions.Gusts`); only on clients whose camera is within `Reach`, so far players spend nothing
		Radius = 34, --@ Studs along the ground it reaches
		Height = 40, --@ Studs above or below the ground under it that it reaches (canopy included)
		Full = 34, --@ Studs of height above the body's ground at or under which it blows at full strength
		None = 70, --@ Studs of height from which it no longer reaches the ground
		Strength = 1, --@ At full
		Flicker = 0.45, --@ Share of turbulence in it, so the foliage thrashes rather than leaning still
		Reach = 220, --@ Studs from the camera to the ground under it within which it is worked out at all
	},

	Downwash = { --@ Jae's `HeliHoverSurface` (dust thrown out in a ring and a flat shock under it) on whatever is under the helicopter while its wash reaches it, emitting in step with the wash and tinted the colour of that surface; over water, ripples too
		Asset = { "Storage", "Particles", "EnvironmentVFX", "HeliHoverSurface" }, --@ Under ReplicatedStorage (copied from Jae's Workspace model; place-only)
		Least = 0.15, --@ Share of the wash's strength under which it stops emitting
		Check = 0.25, --@ Seconds between looks at what is under it (one ray, plus the footprint colour probe)
		Lift = 0.2, --@ Studs above the surface it sits
		Depth = 150, --@ Studs looked down from the helicopter for a surface
		Tint = 0.8, --@ Share of the surface's colour the particles take (multiplied over their own); the rest stays as authored
		Ignore = { { "World", "Live" }, { "World", "Visuals" }, { "World", "Corpses" } }, --@ Under Workspace: never the surface
		Water = { --@ Over a `Water` part: the ripple sheets (`GlobalFunctions.Ripples`) driven out from under it, scaled with the wash
			Ring = "Entry", --@ Kind laid under it every `Every` seconds
			Every = 0.22,
			RingScale = NumberRange.new(1.4, 2.4), --@ At full wash
			Crest = "Wade", --@ Directional crests pushed outward
			Crests = 3, --@ Per ring
			CrestScale = NumberRange.new(1.2, 2.1),
			Drift = 9, --@ Studs a second the crests are blown outward at full wash
			Spread = NumberRange.new(0.25, 0.8), --@ Share of the wash's radius out from the middle a crest starts
		},
	},

	Rumble = { --@ A subtle shake in the view of anyone near a flying helicopter (the nearest one only), through CameraHandler
		Shape = "HeliRumble", --@ CameraLibrary/ShakeLibrary shape knocked over and over
		Interval = 0.07, --@ Seconds between knocks
		Near = 40, --@ Studs from the camera at or inside which it is full
		Far = 160, --@ Studs from which there is none
		Jitter = 0.35, --@ Share each knock is randomly weakened by, so it churns rather than buzzes
	},

	Sound = { RollOff = 700, Near = 40, Fade = 2.5 }, --@ The idle loop's reach (it was authored at 10,000 studs), where it is full, and its fade in and out

	Breach = { --@ It comes out of the arena's border and goes back through it (Jae: the arena is an illusion): only what is inside the border is drawn, so it is seen emerging part by part, and the border's cells glow softly where it comes through (`BorderHandler` `Breach`)
		Soft = 6, --@ Studs across the border over which a part fades in or out
		Lead = 0.6, --@ Share of its own half-length from the border at which it pulses the cells, so the glow is already swelling as the nose comes through
		Strength = 0.6, --@ How strongly it pulses them; a strike is 1
	},

	Detail = 500, --@ Studs from the camera past which a flight is only updated every `Slow` seconds
	Slow = 0.2,
} :: Types.Config
