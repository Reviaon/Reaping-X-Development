local Types = require("./Types")

return {
	Status = "IsSwimming", --@ Held for the whole swim; a StatusLibrary entry (walk 0, jump 0)
	ModeAttribute = "SwimMode", --@ "Surface" or "Diving", on the character
	RotateStatus = "NoRotate", --@ Keeps ShiftLock's turning off while the constraint faces the body
	SprintStatus = "IsSprinting", --@ Picks the fast pace
	RefusedBy = { IsRagdolled = true, InPairScene = true, InOpening = true }, --@ No swim starts under these, and one running stops when they arrive
	JointOwnerAttribute = "RootJointOwner", --@ Claimed while the lean writes the root joint, so LeanComponent stands aside

	EnterDepth = 0.5, --@ Studs of water over the root that start a swim (R6: head centre +1.5, feet -3)
	ExitDepth = 0.25, --@ Under this, with ground under the feet, the swim ends
	ExitGrace = 0.15, --@ Seconds the exit must hold; a wave is not a shore
	StandColumn = 4, --@ Floor to surface under this is waded, not swum
	StandMargin = 0.4, --@ A swim starts only past StandColumn + this, so wading and swimming can't hand the body back and forth
	StandReach = 6, --@ Studs down the floor is looked for when judging wading
	GroundReach = 3.3, --@ Studs down from the root ground is looked for on exit
	HeadHeight = 1.6, --@ Root this far under the surface while not sinking counts as surfaced
	SinkLook = 0.25, --@ A dived heading pointing further down than this (its Y) stays under
	Slack = 2, --@ Studs the root may be above the surface and still be asked about it

	ObstacleReach = 2.5, --@ Studs ahead the root's block is swept for walls
	WallNormal = 0.5, --@ A hit more upward than this is ground and lets the body through
	ObstacleShape = Vector3.new(1, 0.5, 1), --@ Share of the root's size swept; half height so a cast starting in the floor sees nothing

	TransitionFallback = 1, --@ Seconds a one-shot holds the body when its track has no length yet
	HoldBreak = { --@ Role -> seconds into its hold after which movement input ends it, the clip fading under the strokes; a role not listed holds for its whole clip
		Resurface = 0.2, --@ The clip is 1.25 s; held whole it was a long pause before swimming again
		Dive = 0.2, --@ An E plunge or a dive from height: held whole, the body hung on the clip's tail before it could swim
		Dive2 = 0.2,
	},
	DiveRoom = 5, --@ Studs of water under the root needed to dive at all

	PlungeSpeed = 108, --@ Falling in faster than this dives on its own: about a 30-stud drop (60 dived from 9 studs, which Jae found too eager)
	RunPlungeSpeed = 20, --@ The same after a sprint jump (`RunStatus` still held on entry): running into deep water dives
	RunStatus = "IsRunJumping",
	PlungeMax = 40, --@ Most downward speed carried into the swim

	DiveLead = 0.65, --@ Seconds into the dive clip the root meets the water. Both clips wind up for 0.3 s, roll head-down by 0.5 and stay head-down with the hands leading through about 0.9, so the body enters on the dive frames. A shorter fall starts the clip part-way in, so entry still lands here
	DiveGrace = 0.35, --@ Seconds a dive begun in the air waits for water that never comes; ground under the feet, or a path that no longer ends in deep water, drops it at once

	FloorClearance = 3.5, --@ Studs off the floor descent is braked to
	FloorBrake = 40, --@ Braking: descent is clamped to sqrt(2 * FloorBrake * (room - FloorClearance))
	FloorLook = 24, --@ Studs down the floor is looked for

	SurfaceSpeed = 7, --@ Studs a second at the surface
	SurfaceSprint = 15, --@ Was 11
	DivingSpeed = 7, --@ Studs a second under; steered by the camera, pitch included
	DivingSprint = 15, --@ Was 11

	BoostSpeed = 2, --@ The diving pace is multiplied by this through a boost
	BoostAhead = 0.5, --@ How far forward (against the camera's look) the swimmer must be heading to earn one
	BoostFrame = 0.5, --@ Seconds into the stroke the push lands
	BoostCooldown = 1.5, --@ Seconds after a boost ends before another
	BoostFieldOfView = 12, --@ Degrees wider the lens opens while the push drives
	BoostLensTime = 0.25, --@ Seconds to open
	BoostLensBack = 0.45, --@ Seconds to come back
	BoostLensStyle = Enum.EasingStyle.Quad,
	BoostLensDirection = Enum.EasingDirection.InOut,

	DiveSpeed = 12, --@ The plunge off the surface pushes down this fast for DiveTime
	DiveTime = 0.45,
	Entry = { --@ Every dive into the water comes to rest the same depth under, the E plunge's own: E at the surface and a fall from any height (the dive leap keeps its shallow dip). Steering takes over at once
		Depth = 6.6, --@ Studs of water over the root where it stops (E measured 6.6–6.8 before this; falls from 12–60 studs sank 19–35 and kept going)
		Brake = 120, --@ Descent is held under sqrt(2 * Brake * studs left), so a fast fall slows into the depth; the 40 a fall carries in needs about 6.7 studs
		Settle = 0.1, --@ Studs short of the depth that count as arrived
		Rest = 1, --@ Studs a second of descent still allowed when it lets go
	},

	Acceleration = 6, --@ 1 - exp(-rate * dt) of the gap to the wanted velocity closed a frame while asked to move
	Drag = 4, --@ The same, while not

	FloatDepth = 0.6, --@ Studs under the surface the float aims the root while treading (it settles about 0.25 higher); the water is opaque, so this sets how much of the swimmer shows (UFG's 1.3 hid the torso and half the head)
	FloatStroke = 0, --@ Where it aims instead while swimming forward at the cruise pace; the surface crawl lays the body flat, so it rides higher to keep the head out

	FloatForce = 40000, --@ Soft enough that a rising floor pushes the body out
	FloatVelocity = 16,
	FloatResponsiveness = 20,

	MoveForce = 350000, --@ Per unit of mass; overwhelms gravity in both modes
	TurnTorque = 650000,
	TurnResponsiveness = 15,

	Effect = { "Storage", "Particles", "MovementVFX", "Swimming", "Wake" }, --@ Under ReplicatedStorage; the wake worn at the surface while moving
	WakeParticles = false, --@ The wake's spray at the root; off now that WaterHandler/Limbs sprays where each part cuts the water (its sound still plays)
	EffectTimeout = 10,
	EffectFadeIn = 0.2,
	EffectFadeOut = 0.4,
	EffectPitch = NumberRange.new(0.92, 1.08), --@ Times its sounds' speed, drawn again each time they start

	BodyEffect = "Movement.SwimBody", --@ ClientEffects paths, played here and relayed to every other client
	SplashEffect = "Movement.WaterSplash",
	SplashSpeed = 12, --@ Only an arrival faster than this splashes
	SplashParts = { "Head", "Torso", "Left Arm", "Right Arm", "Left Leg", "Right Leg" }, --@ The splash goes off the moment the lowest corner of any of these meets the water (hands first in a dive, feet in a drop), not when the root is under
	SplashGap = 1, --@ Seconds after a splash before another; the swim starting just after doesn't splash twice. The splash is sized by the body's whole speed at contact against `DiveSplashSpeed`, so a dive leap's forward speed counts
	DiveSplashEffect = "", --@ The 3D droplets thrown up on entry and exit ("Movement.DiveSplash"); "" for none (Jae removed them 2026-12-10)
	DiveSplashSpeed = 60, --@ Arrival speed of a full-size dive splash
	DiveSplashMax = 1.5, --@ Largest a dive splash gets
	Tread = { --@ Treading water at the surface (the idle): each hand's outward sweep pushes a part-ring ripple out along the water, on the idle clip's beat; the ripples are attached to the swimmer (`Ripples` `Attach`), so they move and turn with them
		Kind = "Wade", --@ Ripples kind; directional, its crests face the way the hand is moving when it goes down
		At = 0.45, --@ Seconds into the idle clip (2.17 s) the ripple goes down: the end of the push under the surface, the hand 2.2 studs out and 1.4 ahead. The hands touch down 2 studs in front of the chest at 0.15 s, push out and back under the surface to here, then skim on to the sides (2.8 out, level with the body) by 0.8 s
		MinSweep = 0.005, --@ Least studs the hand moved since the last frame for its motion to set the ripple's direction; slower, it faces straight out to that side
		Drift = 2.5, --@ Studs a second the ripple slides along the hand's push (out and back) as it plays
		Scale = 0.9, --@ Against the kind's own size
		Duration = 1.2, --@ Seconds it plays
		Transparency = 0.3,
		MinWeight = 0.5, --@ Least weight the idle clip must have, so a stroke fading out doesn't ripple
		Hands = { --@ Arm part and which side of the body it pushes toward
			{ Arm = "Left Arm", Side = -1 },
			{ Arm = "Right Arm", Side = 1 },
		},
	},
	Exit = { --@ Jumping out of the water (Space, the dive leap, the land leap): the arrival splash and droplets at the root
		Ripple = "Exit", --@ Ripples kind laid on the water by a straight-up jump; a sprint leap lays `DiveLeap.Ripple` instead
		Scale = 0.8, --@ Size of a straight-up jump's splash against a full dive's
		LeapScale = 1, --@ The same for a sprint leap along the input
		Droplets = 0.7, --@ Droplets thrown, against the splash's size
		Carry = 8, --@ Studs a second a leap's droplets are thrown along its heading
		Volume = 0.7, --@ Splash sound, against an arrival's
	},

	MoveKeys = { --@ Fallback when a platform-stood humanoid stops reporting MoveDirection
		Forward = Enum.KeyCode.W,
		Backward = Enum.KeyCode.S,
		Left = Enum.KeyCode.A,
		Right = Enum.KeyCode.D,
	},
	DiveKey = Enum.KeyCode.E, --@ At the surface, plunges
	BoostKey = Enum.KeyCode.Space, --@ Under water while swimming forward, a hard stroke
	LeapKey = Enum.KeyCode.Space, --@ At the surface, jumps straight up out of the water (a ledge climb replaces this later); sprinting, it leaps along the input even against a bank
	LeapSpeed = 50, --@ Studs a second upward, the normal jump (StatusLibrary's default JumpPower)
	LeapGrace = 0.6, --@ Seconds after a leap no swim starts while the body still rises
	RollHandler = "RollHandler", --@ Handler a land leap hands its touchdown to (the forward roll)
	DiveLeap = { --@ Space at the surface while sprinting, in whichever direction: a dive out of the water along that direction and back in, under, and up again, on the dive clip tilted along the path. A path that comes down on ground or shallow water is the land sprint jump instead, launched straight up when a bank is right ahead
		Speed = 35, --@ Studs a second forward (the sprint's walk speed, which carries it in the air)
		Rise = 56, --@ Studs a second upward; with Speed about an 8-stud-high, 20-stud-long arc (50 gave 6.4 high)
		Roles = { "Dive2" }, --@ Clips drawn from per leap. Dive2 pulls up forward under water; Dive keeps rolling into a front somersault, which reads as turning round
		StartAt = 0.1, --@ Seconds into the clip it starts, past the crouch, arms already going overhead
		EntryAt = 0.6, --@ Seconds into the clip it reaches as the body meets the water again (rolled head-down, hands leading); the clip's speed is set from the airtime to land it there
		Priority = Enum.AnimationPriority.Action4, --@ Over the land fall and walk clips the humanoid plays in the air
		Fade = 0.1, --@ Seconds the clip fades in
		EndFade = 0.2, --@ Seconds it fades out on re-entry or landing
		MaxAirtime = 1.5, --@ Seconds after which a leap that never came down ends
		MaxTilt = 100, --@ Most degrees the body is pitched forward over the clip's own pose, so its head points along the flight path
		BackTilt = 40, --@ Most degrees it is pitched back, where the clip's plunge is steeper than the path
		TiltFrequency = 9, --@ How quickly the tilt follows the path; the clip rolls head-down in about 0.2 s, so slower trails it
		Recheck = 0.05, --@ Seconds between re-reads of the path in the air; a leap steered toward land drops the dive clip for the land fall
		Ripple = { --@ The ripple a sprint leap lays leaving the water and coming back in: a dive's, one fixed size at both ends (Jae: the size of diving into the water)
			Kind = "Entry",
			Scale = 1.4, --@ Against the Entry sheet's own 14 studs, so 19.6: what a dive from height draws (any fall of about 18 studs or more arrives fast enough to hit WaterSplash's 1.4 cap)
		},
		Under = { --@ Back in the water: a shallow dip down and up again before surfacing, the dive clip playing on through its under-water turn
			Duration = 1, --@ Seconds from entry to coming back up; the dip sinks for the first half and rises for the second
			DipSpeed = 4, --@ Studs a second down at entry and up at the end (a cosine between)
			EntrySink = 10, --@ Most studs a second down carried in from the fall; the full fall speed sank the dip 6.5 studs
			Brake = 16, --@ How quickly the entry speed gives way to the dip; at the swim's own `Acceleration` it sank 12–13 studs and took over 2 s
			ClipEnd = 1.9, --@ Seconds into the dive clip it reaches as the dip ends (turned level under water)
			MaxTime = 3, --@ Seconds after which a dip that never surfaced hands back to ordinary diving
			Break = 0.15, --@ Seconds after entry from which movement input ends the dip and swimming carries on at the surface, ready to leap again
		},
	},
	Arc = { --@ The path a leap or fall is swept along to see whether it comes down in water deep enough to dive or on ground
		Step = 0.05, --@ Seconds between swept points
		FeetDrop = 3, --@ Studs under the root the feet are swept too (R6), so a bank the legs would hit counts
	},
	MoveThreshold = 1e-3,

	Animations = { --@ Role -> Animation name under Storage.Animations
		Idle = "SwimIdle",
		Forward = "SwimForward",
		ForwardSurface = "SwimForwardSurface",
		Backward = "SwimBackward",
		Left = "SwimLeft",
		Right = "SwimRight",
		Dive = "SwimDive",
		Dive2 = "SwimDive2",
		Resurface = "SwimResurface",
		Boost = "SwimBoost",
	},
	DiveRoles = { "Dive", "Dive2" }, --@ One drawn at random per plunge
	StrokeBands = { --@ Level strokes as a ring by angle against the body's facing; Left is narrower, so forward-left is mostly crawl
		Forward = 0,
		Right = 90,
		Backward = 180,
		Left = { Angle = 270, Width = 60 },
	},
	StrokePhases = { --@ Role -> where in its own cycle that clip sits against the ring (0–1). Diagonals blend two clips; in step, the side strokes snapped an arm 60–145° in a frame against a forward stroke. Each pair's clean range was measured, and these sit at least 0.10 inside every one (side minus forward: Left−ForwardSurface 0.40–0.90, Left−Forward ±0.2, Right−Forward −0.25 to +0.2, Right−ForwardSurface 0.25–0.40; anything against Backward is clean)
		ForwardSurface = 0,
		Forward = 0.45,
		Backward = 0,
		Left = 0.52,
		Right = 0.30,
	},
	ModeStrokes = { --@ Per mode, which track fills a band; the band stays the same
		Surface = { Forward = "ForwardSurface" },
	},
	IdlePriority = Enum.AnimationPriority.Action2, --@ Over the sprint (Action)
	StrokePriority = Enum.AnimationPriority.Action3,
	FadeTime = 0.2,
	StrokeRateMin = 0.7, --@ Stroke speed as a share of the cruise pace (not the sprint's), clamped, so sprinting strokes faster
	StrokeRateMax = 1.9, --@ Was 1.4; the sprint (15 / 7) strokes at this

	LeanPitchMax = 35, --@ Degrees the root joint leans toward the camera's look
	SurfacePitchDown = 0, --@ Degrees it may pitch forward toward a downward look at the surface; more tips the head under the opaque water
	LeanYawMax = 25,
	LeanRollMax = 25, --@ Degrees it banks into a turn
	LeanBankPerRadian = 8, --@ Degrees of bank per radian a second of camera turn
	BoostPitchMax = 45,
	BoostYawMax = 30,
	BoostRollMax = 40,
	BoostBankPerRadian = 12,
	TurnSmoothing = 8,
	TurnWindow = 0.12, --@ Seconds of camera history the turn rate averages over
	RollFrequency = 5, --@ How fast the bank follows; lower is floatier
	LeanFrequency = 1.5, --@ Pitch and yaw follow speed; lower is calmer
	BoostLeanFrequency = 2.5,
	LeanEngageTime = 1, --@ Seconds to fade the lean in
	LeanReleaseTime = 1, --@ Seconds to fade it back to rest
	LeanRollSign = -1,
	LeanRollAxis = "Spine", --@ "Spine" rolls about the torso's length, "Look" about its chest-forward

	IdleRate = 20, --@ Looks a second for water while dry and not falling
	IdleFall = 12, --@ Falling faster than this, every frame, so a dive begun in the air is timed
} :: Types.Config
