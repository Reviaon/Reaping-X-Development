local RoundLook = require("./RoundLook")
local Types = require("./Types")

return {
	Model = { "Storage", "Models", "RetrievalHelicopter" }, --@ Under ReplicatedStorage: Jae's helicopter (place-only)
	Folder = { "World", "Visuals" }, --@ Under Workspace: where flights and lifted bodies are put
	Names = { --@ The pieces of the model, by name, wherever they sit in it; each moving piece turns about its own pivot
		Rotor = "MainRotors", --@ Spun about its up, the two sides against each other
		Door = "PortDoor", --@ The hatch doors in the belly
		Claw = "Pickup Claw", --@ Lowered on the cables from where it is stowed
		Jaw = "GrabJaw", --@ Its jaws
		Cables = "Cables", --@ Stretched between the winch and the claw
		Table = { "Winch Frame", "Drum" }, --@ Turn with the claw as it lines up with the body
		Traverse = "Fork", --@ The turret's part that turns all the way round, carrying the rest beside it
		Elevation = "Carriage", --@ The turret's part that tips up and down, carrying the guns
		Muzzles = { "Muzzle L", "Muzzle R" }, --@ Attachments its rounds leave from, one after the other
		Nose = "Cockpit", --@ A part at the front and one at the back, so the nose is known
		Tail = "Tailplane",
	},

	Spin = 28, --@ Radians a second the rotors turn, always, from the moment it appears
	Doors = 120, --@ Degrees each hatch door swings down and out

	Claw = { --@ Studs with the model at scale 1; grown with `Scale`
		Length = 2.4, --@ From the jaws' hinges down to their tips
		Hold = 1.65, --@ From the jaws' hinges down to the middle of the torso they hold
	},

	Jaws = { --@ Degrees each jaw hangs outward from its hinge; 0 has the tips touching
		Fold = 5, --@ Stowed, through the hatch (it only just fits at this) and shut on the body
		Open = 62, --@ Coming down on the body
		Spread = 9, --@ Studs of cable, once clear of the hatch, over which they open
		Shut = NumberRange.new(0.12, 0.8), --@ Share of the time on the ground (server `Route.Grab`) over which they close
	},

	Turret = { --@ How the guns under its nose look; who they shoot, when and how hard is the server's (`RetrievalService` `Turret`)
		Turn = 200, --@ Degrees a second they swing round
		Low = -88, --@ Degrees they tip at most down
		High = 12, --@ And up
		Look = RoundLook, --@ How a round looks, from muzzle to impact
		Round = { --@ What a round does on its way; its speed is the server's too (`Carrier.Config.Round`)
			Ground = "ProjectileHitObstacle", --@ `Storage.Particles.CombatVFX.Hit` debris where it strikes the world, tinted that surface's colour, with `Look.Impact` over it; on water it splashes
			Heard = { --@ SoundService paths
				Ground = "Environment.Carrier.BulletHitGround",
				Metal = "Environment.Carrier.ProjectileHitMetal", --@ On the materials in `Metals`
				Body = "Environment.Carrier.BulletHit",
				Whiz = "Environment.Carrier.BulletWhiz", --@ Passing the player's own head
			},
			Metals = { [Enum.Material.Metal] = true, [Enum.Material.DiamondPlate] = true, [Enum.Material.CorrodedMetal] = true, [Enum.Material.Foil] = true },
			Whiz = { Within = 14, Every = 0.09 }, --@ Studs from their head a round must pass to be heard, and the fewest seconds between two
			Doubt = { Within = 3, Wait = 0.08 }, --@ A round passing this many studs from its target waits this many seconds for the server to say it landed before it whizzes or strikes what is behind them, so one that hits doesn't do both
		},
		Blood = { --@ Where a round strikes a tribute it spews from the wound: made of Jae's own blood, tied to the limb it struck
			Effects = { "Storage", "Particles", "CombatVFX", "Hit" }, --@ Under ReplicatedStorage: where the effects below are
			Reach = 5, --@ Studs either side of where the server says it landed that the body is looked for along the round's path
			Clear = 1.5, --@ Seconds before it is cleared
			Burst = { Effect = "HeavyBluntHit", Name = "Blood", Count = 1, Scale = 0.75 }, --@ The splatter at the wound: this effect's emitters of that name
			Back = { --@ Thrown back out the way the round came in
				Effect = "ProjectileHitLimb",
				Name = "Blood",
				Count = 4,
				Spread = 32,
				Speed = NumberRange.new(7, 22),
				Life = NumberRange.new(0.3, 0.6),
				Size = NumberSequence.new(0.9, 0.35),
				Fall = 70,
			},
			Through = { --@ And out the far side, along its path
				Effect = "ProjectileHitLimb",
				Name = "Blood",
				Count = 5,
				Spread = 20,
				Speed = NumberRange.new(14, 38),
				Life = NumberRange.new(0.3, 0.65),
				Size = NumberSequence.new(1.1, 0.35),
				Fall = 70,
			},
		},
		Shake = { --@ Each round knocks the view of anyone near its path, from the gun to where it strikes: short and hard (Jae)
			Shape = "TurretShot", --@ CameraLibrary/ShakeLibrary shape
			Near = 10, --@ Studs from the path to the camera at or inside which it is full
			Far = 90, --@ Studs from which there is none
		},
		Flash = { --@ At the muzzle, each round
			Life = 0.05, --@ Seconds the light stays on
			Color = Color3.fromRGB(255, 214, 120),
			Brightness = 0.35, --@ The hull is close and pale, so a little goes a long way
			Range = 7,
		},
		Tail = 0.15, --@ Seconds a gun's last shot takes to fade when it fires again, so every shot in a burst is heard on its own
		Kick = 2.5, --@ Degrees the guns jump with each round
		Heard = "Environment.Carrier.TurretFiring", --@ SoundService path at the muzzle each round; all of these are Jae's takes under `Storage.Sounds.Environment.Carrier` (place-only), a folder each, whose `Pitch` attribute is how far each play strays
	},

	Glance = { --@ A shot bouncing off the hull; how it bounces is `ProjectileService.Config.Glance`
		Effect = "ProjectileHitObstacle", --@ `Storage.Particles.CombatVFX.Hit` effect where it strikes
		Color = Color3.fromRGB(196, 204, 196), --@ Its debris is tinted this
		Heard = "Environment.Carrier.ProjectileHitMetal", --@ SoundService path there
	},

	Cable = { --@ How the claw hangs from the winch
		Swing = 0.04, --@ Studs the claw trails per stud/s/s the helicopter accelerates, per stud of line out (a pendulum lag)
		MaxSwing = 3,
		Pin = 3, --@ Studs of cable before fully out over which the claw settles onto its spot over the body; there it stays put while the helicopter moves about above it, the cables leaning
	},

	Wash = { --@ The rotor wash pushes grass, bushes and leaves outward under it (`GlobalFunctions.Gusts`); only on clients whose camera is within `Reach`, so far players spend nothing
		Radius = 46, --@ Studs along the ground it reaches
		Height = 45, --@ Studs above or below the ground under it that it reaches (canopy included)
		Full = 38, --@ Studs of height above the body's ground at or under which it blows at full strength
		None = 110, --@ Studs of height from which it no longer reaches the ground
		Strength = 1, --@ At full
		Flicker = 0.45, --@ Share of turbulence in it, so the foliage thrashes rather than leaning still
		Reach = 260, --@ Studs from the camera to the ground under it within which it is worked out at all
	},

	Downwash = { --@ Jae's `HeliHoverSurface` (dust thrown out in a ring and a flat shock under it), one under each rotor (Jae), on whatever is there while the wash reaches it, emitting in step with the wash and tinted the colour of that surface; over water, ripples too
		Asset = { "Storage", "Particles", "EnvironmentVFX", "HeliHoverSurface" }, --@ Under ReplicatedStorage (copied from Jae's Workspace model; place-only)
		Least = 0.15, --@ Share of the wash's strength under which it stops emitting
		Check = 0.25, --@ Seconds between looks at what is under it (one ray, plus the footprint colour probe)
		Move = 14, --@ Or studs flown, whichever comes first
		Lift = 0.2, --@ Studs above the surface it sits
		Depth = 200, --@ Studs looked down from each rotor for a surface
		Tint = 0.8, --@ Share of the surface's colour the particles take (multiplied over their own); the rest stays as authored
		Ignore = { { "World", "Live" }, { "World", "Visuals" }, { "World", "Corpses" } }, --@ Under Workspace: never the surface
		Water = { --@ Over a `Water` part: the ripple sheets (`GlobalFunctions.Ripples`) driven out from under it, scaled with the wash
			Ring = "Entry", --@ Kind laid under it every `Every` seconds
			Every = 0.22,
			RingScale = NumberRange.new(1.4, 2.4), --@ At full wash
			Crest = "Wade", --@ Directional crests pushed outward
			Crests = 2, --@ Per ring
			CrestScale = NumberRange.new(1.2, 2.1),
			Drift = 9, --@ Studs a second the crests are blown outward at full wash
			Spread = NumberRange.new(0.25, 0.8), --@ Share of `Reach` out from the middle a crest starts
			Reach = 28, --@ Studs out from under each rotor
		},
	},

	Rumble = { --@ A subtle shake in the view of anyone near a flying helicopter (the nearest one only), through CameraHandler
		Shape = "HeliRumble", --@ CameraLibrary/ShakeLibrary shape knocked over and over
		Interval = 0.07, --@ Seconds between knocks
		Near = 40, --@ Studs from the camera at or inside which it is full
		Far = 200, --@ Studs from which there is none
		Rush = 1.3, --@ How much more it is with it going over flat out; hovering is unchanged
		Speed = 140, --@ Studs a second that is
		Jitter = 0.35, --@ Share each knock is randomly weakened by, so it churns rather than buzzes
	},

	Airflow = { --@ What the air does round it when it is flown hard
		Vapour = { --@ Ribbons torn off its wing tips as it banks and flares
			Tip = Vector3.new(29, 7.6, 9), --@ Studs at scale 1 from the hatch's mouth to the right wing tip's trailing edge
			Texture = "rbxassetid://1075864321",
			Color = Color3.fromRGB(236, 242, 250),
			Transparency = 0.1, --@ At its thickest
			Width = 2.6, --@ Studs at the tip
			Spread = NumberSequence.new(0.5, 2.2), --@ Times that, from the tip to where it has faded
			Life = 2.2,
			From = 14, --@ Studs/s/s it pulls before there is any
			Full = 48,
			Speed = 55, --@ Studs a second from which it is all there; none standing still
			Rate = 5, --@ How quickly it comes and goes
		},
		Exhaust = { --@ From the two engines at its tail, while they drive it forward; out as it flares
			Nozzles = { "Port engine exhaust", "Starboard engine exhaust" }, --@ Attachments on the model
			Speed = 140, --@ Studs a second at which they are wide open
			Push = 0.012, --@ More per stud/s/s it speeds up, less as it brakes
			Least = 0.12, --@ Share under which they show nothing
			Layers = { --@ `Count` is a second, wide open
				{ Texture = "rbxassetid://1075864321", Count = 70, Color = ColorSequence.new(Color3.fromRGB(255, 226, 170), Color3.fromRGB(255, 120, 40)), Size = NumberSequence.new(3, 0.8), Transparency = NumberSequence.new(0.35, 1), Life = NumberRange.new(0.07, 0.1), Speed = NumberRange.new(10, 20), Drag = 0, Spread = 2, Glow = 0.9, Bright = 2 }, --@ Glow
				{ Texture = "rbxasset://textures/particles/smoke_main.dds", Count = 22, Color = ColorSequence.new(Color3.fromRGB(120, 120, 124)), Size = NumberSequence.new(2, 9), Transparency = NumberSequence.new(0.86, 1), Life = NumberRange.new(0.8, 1.3), Speed = NumberRange.new(8, 16), Drag = 1, Spread = 8, Glow = 0, Bright = 1 }, --@ Haze
			},
		},
	},

	Sound = { --@ Its engines, flying and hovering. Volume, speed and roll-off are the Sound instances' own, read every frame, so they can be edited while it flies; what is here is worked over that
		Heard = "Environment.Carrier.Engine", --@ `Storage.Sounds` folder (place-only): every Sound in it loops at once, layered
		Fade = 2.5, --@ Seconds in and out
		Carries = 650, --@ Studs a second sound travels: its pitch rises coming at you and drops as it goes over
		Bend = 0.22, --@ Most of that either way
		Strain = { Full = 45, Pitch = 0.1, Volume = 0.5 }, --@ Pulling this many studs/s/s it works this much harder, so the flare is heard
		Follow = 7, --@ How quickly it follows all that
	},

	Breach = { --@ It comes out of the arena's border and goes back through it (Jae: the arena is an illusion): only what is inside the border is drawn, so it is seen emerging part by part, and the border's cells glow softly where it comes through (`BorderHandler` `Breach`)
		Soft = 14, --@ Studs across the border over which a part fades in or out
		Lead = 0.6, --@ Share of its own half-length from the border at which it pulses the cells, so the glow is already swelling as the nose comes through
		Strength = 0.6, --@ How strongly it pulses them; a strike is 1
	},

	Detail = 900, --@ Studs from the camera past which a flight is only updated every `Slow` seconds
	Slow = 0.2,
} :: Types.Config
