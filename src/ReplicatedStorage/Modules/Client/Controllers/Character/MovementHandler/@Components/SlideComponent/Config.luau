return {
	Status = "IsSliding", --@ Held for the whole slide; StatusLibrary zeroes the walk so the slide alone moves the body
	Source = "Slide", --@ NoRotate source and FOV hold key

	MinEntrySpeed = 24, --@ Flat studs/s the run needs to drop into a slide; slower, the crouch key just crouches
	EntryBoost = 16, --@ Studs/s the drop adds on top of the run; a 35 studs/s sprint drops in at 51 (12 read slightly slow)
	MaxSpeed = 60, --@ Studs/s cap, downhill included

	Friction = 17, --@ Studs/s² lost on flat ground, times the floor's material share; from a 34 studs/s sprint on flat grass 2.0 s and 57 studs
	GravityScale = 0.4, --@ Share of world gravity that pulls the slide along a slope, both ways
	EndSpeed = 11, --@ Studs/s the slide stands up below
	MinTime = 0.4, --@ Seconds before it may stand up on speed
	MaxTime = 2.4, --@ Seconds one slide lasts at most, even downhill
	Cooldown = 2.5, --@ Seconds after a slide before the next can start

	TurnRate = 150, --@ Degrees per second the movement keys (or a held key under a turning camera) bend the slide; at the 47 studs/s drop that carves about an 18-stud radius (60 read as locked to one direction)
	TurnCost = 0.2, --@ Share of speed lost per 180 degrees turned
	BrakeDot = -0.35, --@ Holding against the slide below this dot brakes instead of steering
	Brake = 25, --@ Extra studs/s² lost while braking
	FaceRate = 14, --@ How fast the body turns to face the slide

	ForcePerMass = 4e4, --@ Horizontal force limit per unit of mass
	ImpulsePriority = 1, --@ Below the dive (2), so a dive or knockback takes over

	ProbeDepth = 4, --@ Studs below the root the floor is looked for
	Visuals = "Visuals", --@ World folder (the bow's aim line, arrows, effects) the floor and wall checks look through; they also pass anything that doesn't collide (grass, flowers, water parts)
	AirGrace = 0.15, --@ Seconds off the floor before a slide ends over a ledge
	WallProbe = 2, --@ Studs ahead walls are looked for
	WallHeadOn = 0.7, --@ A wall this square on (dot) stops the slide; shallower ones deflect it
	WallKeep = 0.85, --@ Share of speed kept on a deflection

	Materials = { --@ Friction share per floor material; anything missing uses Default
		Default = 1,
		Ice = 0.35,
		Glacier = 0.4,
		Snow = 0.75,
		SmoothPlastic = 0.9,
		Metal = 0.9,
		Concrete = 1.05,
		Asphalt = 1.1,
		Pavement = 1.1,
		Cobblestone = 1.2,
		Ground = 1.15,
		LeafyGrass = 1.1,
		Sand = 1.5,
		Mud = 1.6,
	},

	CancelOn = { --@ Any of these ends the slide on the spot
		IsStunned = true,
		IsRagdolled = true,
		IsDiving = true,
		IsTackling = true,
		IsSwimming = true,
		IsBlocking = true,
		IsAttacking = true,
		InPairScene = true,
	},

	Windup = { Track = "SlideWindup", Priority = Enum.AnimationPriority.Action2, Fade = 0.1, Speed = 1.2 }, --@ The drop; hands to Loop as it ends
	Loop = { Track = "SlideLoop", Priority = Enum.AnimationPriority.Action2, Fade = 0.15, Speed = 1 }, --@ Held until the slide ends; always looped
	Held = { --@ A weapon in hand swaps the loop for `<weapon><Suffix>` when that clip exists (Bow: BowSlideLoop), and its idle stands aside for the slide
		Attribute = "EquippedWeapon", --@ Character attribute naming the weapon in hand
		Suffix = "SlideLoop",
	},
	BlendOut = { --@ Standing up eases the slide's speed into the walk or sprint instead of snapping to it
		Time = 0.25, --@ Seconds the hand-back takes
		On = { Speed = true, Time = true, Release = true }, --@ Endings that blend; the rest let go at once
	},
	StopFade = 0.3, --@ Seconds the slide's clips blend out on standing up
	JumpFade = 0.12, --@ Seconds they blend out into a jump

	CameraDrop = -1.3, --@ Studs the camera sinks with the body through the slide; rises back over the clips' blend out
	CameraDropTime = 0.3, --@ Seconds the camera takes to sink

	Fov = -8, --@ Degrees held on the camera's FOV through the slide (sprint holds -15)

	Dust = "Movement.SlideDust", --@ ClientEffects path of the dust laid under the slide, played here and relayed to every other client; "" for none
}
