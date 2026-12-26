local FallLibrary = require("@game/ReplicatedStorage/Libraries/CharacterLibrary/FallLibrary")

--@ Distances are studs, rates a second, times seconds. The clips' own numbers (frames, `Path` modules) are what they were animated to: change those and the hands miss the holds
return {
	Status = "IsClimbing",
	RotateStatus = "NoRotate",
	SpentStatus = "JumpSpent", --@ Held after a vault until its key is let go, so it doesn't jump off the top as well

	Refused = { --@ Nothing is grabbed under these
		"IsSwimming", "IsRagdolled", "IsStunned", "GuardBroken", "IsAttacking", "IsBlocking", "IsAiming", "IsDiving", "IsSliding",
		"IsLanding", "IsTackling", "IsPushing", "IsSprintPushing", "IsCarrying", "IsPlacing", "IsGettingUp", "IsEngulfed", "InPairScene", "InOpening",
	},
	Broken = { "IsRagdolled", "IsStunned", "GuardBroken", "IsTackling", "IsEngulfed", "InPairScene", "InOpening" }, --@ These tear a climber off. So does losing any health

	Surface = { --@ What can be held is judged by the part itself, so a new arena needs nothing
		Map = { "World", "Map" }, --@ Under Workspace; only what stands in here
		Through = { "Live", "Visuals" }, --@ Under World; the scan looks straight past these
		Never = { --@ Never held, though they still get in the way
			Tags = { --@ On the part or anything it is in
				"NoClimb", "Water", "SwingDoor", "Gate", "BreakableGlass", "TributeRoom",
				"WindTree", "WindFoliage", "WindHanging", "WindLitter", --@ Nothing that sways holds a body
			},
			Materials = { "Glass", "ForceField", "LeafyGrass", "Neon" },
			Names = { "Leaf", "Leaves" },
		},
		Longest = 3, --@ A part whose longest side is under this is a prop, not a hold
		Faded = 0.9, --@ At or past this transparency it is an unseen wall
	},

	Wall = 0.6, --@ A face whose normal leans up or down by less than this is wall
	Top = 0.6, --@ One that points up more than this is the top of something

	Scan = { --@ Faces are read only in the air with a key held toward something, or while on one
		Interval = 0.08,
		Budget = 0.0007, --@ Seconds of a frame spent reading faces; a patch that needs longer goes on in the next
		Touch = { --@ The lips within arm's reach don't wait for that
			Interval = 0.03,
			Reach = 3.2,
			Heights = { 4, 2.6, 1.2 }, --@ Above the root; between them they see every lip that can be caught
			Fast = 40, --@ Falling at this many studs/s it is every frame, since the hands are only level with a ledge for two or three
		},
		Reach = 7, --@ How far ahead a face is looked for in the air
		Lead = 0.2, --@ Seconds of travel added to that
		Below = 0.15, --@ In a fall, the face the body will be at in this many seconds is read first
		Fan = { 0, 35, -35 }, --@ Degrees either side of the way the keys point
		Heights = { -3, 0.5, 3, 5.5, 8 }, --@ Above the root. Straight ahead and highest is read first, since a jump leaves little time
		Up = { Pitch = 0.8, Every = 5 }, --@ Between rays straight up a wall about to be run, and between the patches opened on the way
		Around = { --@ The patches kept ready round the one in hand, in patches right and up, the likeliest first
			Vector2.new(0, 0), Vector2.new(0, 1), Vector2.new(1, 0), Vector2.new(-1, 0), Vector2.new(0, -1),
			Vector2.new(1, 1), Vector2.new(-1, 1), Vector2.new(1, -1), Vector2.new(-1, -1),
		},
		Again = 1.5, --@ Seconds before the surroundings of the same hold are looked at again

		Patch = 10, --@ The face is tiled into squares this size
		Half = 6, --@ A patch is scanned this far each way from its middle, so neighbours overlap
		Pitch = 1, --@ Between rays
		Standoff = 2,
		Depth = 4,

		Lip = 0.6, --@ The face must fall back this far above a hit for that to be a lip
		Above = 1.5,
		Insets = { 0.4, 0.9 }, --@ How far behind the face its top is looked for; the second is for a face that leans back
		Under = 0.3, --@ A lip is as far out as the face is this far below the top
		Break = 1, --@ Lips side by side whose depth differs by more than this are two ledges
		Run = 3, --@ Lips side by side that make a ledge; fewer make a single hold
		Inner = 5, --@ From this many, the end lips are left off, so the outside hand is still on the ledge
		Slack = 0.75,
		Life = 30, --@ Seconds a hold is remembered
	},

	Graph = {
		Cell = 6,
		Merge = 1,
		MergeFacing = 0.5,
		Spacing = 2, --@ Between holds along a ledge
		Shimmy = 3.2, --@ `Spacing`, and one ray more where two patches meet
		ShimmyRise = 0.75,
		ShimmyFacing = 0.7,
		Reach = 4.5, --@ As far as one hand goes without letting go
		Leap = 9.5, --@ As far as anyone jumps, which is what the clips were animated across. Untitled Forest Game went 14, and 26 down
		Up = 7.5, --@ About what a standing jump clears
		Down = 9,
		Facing = 0.2,
	},

	Corner = {
		Angle = math.rad(40),
		Square = math.rad(15),
		Most = math.rad(150),
		Bend = math.rad(20),
		Blend = 1,
		Link = 5,
		Width = 1,
		Clear = 0.25,
		Pace = 0.6, --@ Share of the shimmy's speed round a square corner
		Probe = { Reach = 5, Depths = { 0.5, 1.5 }, Drop = 0.4 },
	},

	Hang = {
		Outs = { 0.5, 0.85, 1.2 }, --@ The root hangs this far off the face: the least of these at which the body fits
		Drop = 3, --@ and this far under the hands
		Legs = 2.6, --@ Floor this close under the root leaves no room for the legs: such a ledge is gone over, never hung from
		Floor = 3.6, --@ Ground this close with down held is stepped onto
		Overhang = { Drop = 2, Depth = 1.5, Back = 1 }, --@ Where the legs' wall is looked for; none, and they hang free
	},

	Room = { --@ What a body needs clear. Rock doesn't push a climber, so rough faces can't snag or throw one; this is what keeps it out of the rock instead, and nothing is offered that doesn't fit
		Body = { Size = Vector3.new(1.7, 3, 0.8), Offset = Vector3.new(0, 0.7, 0.55) }, --@ Torso and head as the clips carry them, from the root; back is away from the face
		Stand = { Size = Vector3.new(1.7, 3.6, 0.8), Offset = Vector3.new(0, 0.1, 0) }, --@ The same on its feet. It begins over the knees, so a slope is still floor
		Hands = 0.75, --@ Either side along the lip
		Arcs = { 0, 0.6, 1.2 }, --@ A move swings out by the least of these that clears what is between its holds
		Steps = 4, --@ Parts a swung way, or one round a corner, is checked in
		Free = { 0, 0.5, 1, 1.5, 2 }, --@ How far off the face a body that lets go in a tight spot is put, so the rock doesn't throw it
	},

	Mover = {
		Force = 100000,
		Responsiveness = 80,
		Torque = 1000000,
		Turn = 30,
		Path = 150,
		Most = 60, --@ Studs/s the held place may move at. Anything faster is a jump from one place to another, and is swung through instead
		Lost = { Studs = 4, After = 0.25 }, --@ This far from where it is held for this long, something else has the body
	},

	Swing = { --@ The body carries on past a hold it caught and settles back under it
		Keep = 0.175,
		Along = { Stiffness = 80, Damping = 20 },
		Out = { Stiffness = 150, Damping = 24 }, --@ In to the face from however far off it was caught
	},

	Catch = { --@ Taking a ledge out of the air: a key held toward it, or falling into it with none held, and the hands near enough
		Low = 1, --@ Least a ledge may be above the root
		High = 4.2, --@ and most
		Across = 2.7,
		Facing = 0.4, --@ How squarely the keys must point at it
		Rise = 6, --@ Not while still going up faster than this: a jump that clears the ledge should
		Fallen = 25, --@ Studs fallen past which nobody's hands hold. A sprint jump to a ledge level with its take-off reaches it 10 down, and to one 15 lower, 24
		Bare = 55, --@ Studs/s down from which it is a fall: more than a standing jump lands at (50). The hands go out with no key held, and take the weight in a hang even with Space held
		Drift = 4, --@ With none held, the way the body moves is where it reaches if it moves at least this fast, else the way it faces
		Lockout = 0.35, --@ The hold just lost can't be caught again for this long
		LetGo = 0.45, --@ Nothing is caught this soon after letting go on purpose
		Give = 0.8, --@ Studs the view gives as the weight comes onto the hands, at the fastest catch

		Weight = { --@ What a fall does to the arms that stop it. The times are the clips' own (`tools/climb-catch.luau`)
			From = 35, --@ Studs/s down from which they feel it: 3 studs fallen
			Bump = 0.1, --@ Seconds that speed still counts once the wall has stopped the body
			Low = 0.1, --@ Least the ledge may then be above the root: the hands have it on the way past
			Torn = 9, --@ Studs fallen from which one hand is torn off
			Stretch = 0.55, --@ Studs past its hang the body is let down at most, on top of what the clip stretches
			Least = 14, --@ How hard it is drawn back under the hands, a second
			Grip = 0.06, --@ Seconds a hand takes to close on the ledge, or to be torn off it
			Fade = 0.05,
			Clips = {
				Both = { Clip = "ClimbCatch", Length = 0.9, Free = 0.5 },
				Left = { Clip = "ClimbCatchLeft", Length = 1.45, Free = 1, Off = { Side = "Right", From = 0.2, To = 0.9 } }, --@ Named for the hand that holds
				Right = { Clip = "ClimbCatchRight", Length = 1.45, Free = 1, Off = { Side = "Left", From = 0.2, To = 0.9 } },
			},
			Brace = { --@ The hands going out for it
				Clip = "ClimbReach",
				Ahead = 0.25, --@ Seconds before they are level with a ledge
				Level = 1.2, --@ Studs above the root that clip has them
				Linger = 0.1, --@ Seconds they stay out once nothing is coming
				Fade = 0.1,
			},
		},
	},

	LetGo = { Enum.KeyCode.C, Enum.KeyCode.ButtonB },
	Sink = 0.15, --@ Seconds down is held, with no hold below to go to, before that lets go too
	Leap = { Enum.KeyCode.Space, Enum.KeyCode.ButtonA },
	Buffer = 0.4, --@ Seconds a Space pressed too early is remembered, with the way held then; it goes off the moment the hands are free
	WindUp = 0.07, --@ Seconds of a leap's clip kept before the body sets off. The rest is crouch, felt as a late key

	Ladder = { --@ Roblox's own climb takes any stack of thin ledges for a ladder, so it is on only in front of a real one (a TrussPart), or while on it
		Interval = 0.15,
		Reach = 3,
		Heights = { -2, 0.5 },
	},

	Shimmy = {
		Speed = 6, --@ Between a crouch (5) and a walk (10)
		Authored = 6, --@ What the clip was animated to; it plays at the share of it the body moves at, so the hands never slide
		Facing = 0.5,
	},

	Reach = { Facing = 0.72, PerStud = 0.1 },

	Step = { --@ One hand, then the body, then the other hand
		Duration = 0.6, --@ What the clips were animated to
		Frames = 36,
		Travel = { From = 2, To = 28 },
		Arc = 0.2,
		Hands = { Lead = { Lift = 13, Plant = 28 }, Trail = { Lift = 28, Plant = 50 }, Fade = { Out = 2, In = 3 } },
		SideLead = 0.85,
		Chain = 3, --@ Frames skipped when one step runs into the next

		Prefix = "ClimbStepShort",
		Clips = { { Name = "Up", Angle = 0 }, { Name = "Down", Angle = 180 } }, --@ Degrees off straight up; anything between is blended
	},

	Pick = { Aim = 0.85, Facing = 0.5, PerStud = 0.037 }, --@ How squarely the keys must point at a hold to be leapt to, tightest first

	Lunge = { --@ Both hands at once, to a hold just out of reach
		Under = 6, --@ Further than this it is a leap
		Rate = 1,
		Frames = 35,
		Cancel = 10, --@ Frames before the end from which a held key, or Space, goes straight on
		Out = { Min = 0.5, Max = 1.4 },
		Arc = 0.5,
		Shapes = {
			{
				Angle = 0,
				Clips = { Left = "ClimbLungeShortUp", Right = "ClimbLungeShortUp" },
				Paths = { Left = "LungeUp", Right = "LungeUp" },
				Travel = { From = 6, To = 24 },
				Hands = { Lead = { Lift = 12, Plant = 22 }, Trail = { Lift = 12, Plant = 22 }, Fade = { Out = 2, In = 3 } },
			},
			{
				Angle = 24,
				Clips = { Left = "ClimbLungeShortDiagL", Right = "ClimbLungeShortDiagR" },
				Paths = { Left = "LungeDiagonalLeft", Right = "LungeDiagonalRight" },
				Travel = { From = 6, To = 24 },
				Hands = { Lead = { Lift = 11, Plant = 24 }, Trail = { Lift = 11, Plant = 24 }, Fade = { Out = 2, In = 3 } },
			},
			{
				Angle = 180,
				Clips = { Left = "ClimbLungeShortDown", Right = "ClimbLungeShortDown" },
				Paths = { Left = "LungeDown", Right = "LungeDown" },
				Travel = { From = 15, To = 33 },
				Hands = { Lead = { Lift = 12, Plant = 23 }, Trail = { Lift = 12, Plant = 23 }, Fade = { Out = 2, In = 3 } },
			},
		},
	},

	Dyno = { --@ Off the wall altogether, along the clip's own path
		Radius = 1.75, --@ Within this of the hold at the end is caught
		Checks = 5, --@ Parts that path is checked in before it is leapt
		Fit = { Min = 0.5, Max = 1.2 }, --@ How far a clip's path is drawn in or out for a shorter or longer leap
		Side = { From = 62, To = 118 }, --@ Degrees off straight up that go sideways, however near: no lunge was made for that way
		Launches = { --@ The nearest `Angle` is used; one with sides has a clip for each
			{ Angle = 0, Left = { Clip = "ShortDyno", Path = "DynoUp", Rate = 1 }, Right = { Clip = "ShortDyno", Path = "DynoUp", Rate = 1 } },
			{ Angle = 48, Left = { Clip = "DiagonalDynoLeft", Path = "DynoDiagonalLeft", Rate = 1 }, Right = { Clip = "DiagonalDynoRight", Path = "DynoDiagonalRight", Rate = 1 } },
			{ Angle = 90, Left = { Clip = "DynoLeft", Path = "DynoLeft", Rate = 1, Aim = true }, Right = { Clip = "DynoRight", Path = "DynoRight", Rate = 1, Aim = true } },
			{ Angle = 180, Left = { Clip = "DownDyno", Path = "DynoDown", Rate = 1 }, Right = { Clip = "DownDyno", Path = "DynoDown", Rate = 1 } },
		},
	},

	PullUp = {
		Clip = "ClimbPullUp",
		Path = "PullUp",
		Rate = 1,
		Stand = 3,
		Depths = { 1.5, 1, 2.2 }, --@ How far in from the lip the body may end up, first choice first: on the floor there, or past a thinner wall and down behind it
		Above = 2, --@ How much higher than the lip that floor may be
		Slack = 0.75, --@ and how much lower
		Out = 0.9, --@ How far off its hang the clip carries the body as it goes up
		Below = 40, --@ How far down behind a thin wall the ground is looked for
		Leave = 0.7, --@ Seconds into the clip from which a held key walks on, instead of finishing the stand
		Carry = 0.7, --@ Share of a run at the wall that is still there on the far side of it, with a key held
		Spare = 0.6, --@ Seconds past the clip's end after which it is let go of whatever happened
		Again = 0.15, --@ Seconds on top before the next wall may be gone over
	},

	Vault = { --@ The pull up without the hang, joined partway through its clip at the height the body is already at
		Reach = 3, --@ Studs from the root a wall is gone over from with Space
		Heights = { -1.6, 0, 1.6 }, --@ Where the wall is looked for, above the root
		Low = -0.9, --@ Its top must be this far above the root or more: 2 studs off the ground is a step the body takes by itself
		High = 3.4, --@ and no more than this, or it is jumped at first

		Auto = { --@ With nothing but a movement key
			Height = -1.2, --@ The one ray a step on foot costs is cast this far above the root
			Facing = 0.75, --@ How squarely the keys must point at the wall; along one, nothing happens,
			Front = 0.5, --@ and how squarely the body must face the way they point
			Run = 14, --@ From this many studs/s it goes over without breaking stride,
			Near = 1.6, --@ this far from the wall, where the clip goes up,
			Ahead = 0.07, --@ plus the way run in this many seconds
			Foot = { Height = -2.5, Slack = 0.35, Lean = 0.36 }, --@ and only if the wall stands up from the ground: its foot is no nearer than `Slack`, and this much for every stud up. A flight of stairs has a step in front of that
			Press = 0.2, --@ Slower than that, the wall must be leaned on for this many seconds
			Touch = 1.4, --@ How near the root is to a wall being leaned on
			Chest = 2, --@ In the air a ledge no higher than this above the root is gone over without a hang,
			Fall = 20, --@ unless falling faster than this: then the hands have to take the weight first
			Hold = 0.3, --@ Seconds of up held on a hang before it goes over
			Drop = FallLibrary.Safe, --@ Studs down behind it from which it waits for Space: nothing goes over by itself into a fall that hurts
			Again = 0.25, --@ Seconds before a wall that couldn't be gone over is tried again,
			Air = 0.05, --@ and in the air
		},
	},

	WallRun = { --@ Up a face too tall to vault, into whatever its top calls for: over it, a leap, or a hang. Walked up to, run at or leapt at, it goes as high
		Clip = { --@ `WallRun`: two strides to a loop, played at the pace it was made for
			Length = 0.6667,
			Plants = { Right = 0.07, Left = 0.4033 }, --@ Seconds into it each foot takes the wall
			Lead = 0.05, --@ Seconds before that it is joined on, for the foot already in front
		},
		Out = 1.3, --@ How far off the face the root runs, at which the clip's feet are on it

		From = { --@ What starts one
			Speed = 14, --@ Studs/s into the wall from which its speed still counts
			Late = 0.25, --@ this many seconds after the wall has stopped the body. A walk is 10, a sprint 30
			Foot = { Near = 2.4, PerStud = 0.1 }, --@ Studs from the wall for Space on foot, and this much more for every stud/s
			Air = { Speed = 8, Near = 1.6, PerStud = 0.07 }, --@ The same for a leap that meets one, going at least this fast into it
			Leaving = 30, --@ Going up faster than this it has left the floor: the steepest slope is run up slower
			Fall = 12, --@ Not while falling faster than this
		},
		Face = { --@ and what sort of wall
			Heights = { 0, 3, 4.6 }, --@ It must be there at all of these above the root. A lower top is caught or vaulted
			Lean = 0.4, --@ Least upright a face may be, as how far its normal points up or down
			Break = 1.5, --@ Most its depth may differ between those
			Width = 0.7, --@ Either side it must also be there
			Facing = 0.8, --@ How squarely it must be run at
			Clear = 2.5, --@ Studs clear overhead
		},

		Rise = { Most = 13, Least = 3 }, --@ Studs over the ground a run carries the body, what a leap had already risen included; and the least it adds to one
		Speed = { First = 17, Last = 8, Side = 5, Rate = 18 }, --@ Studs/s up as it begins and ends, and along the wall with a side key held. The feet were animated at about 14
		Responsiveness = 200,

		Follow = { --@ How the body keeps to the face
			Heights = { -1.5, 1.2 }, --@ Where the face is felt for, from the root
			Reach = 2,
			Most = 9,
			Rate = 15,
			Turn = 9,
			Coming = 3, --@ Still this far off it,
			Held = 0.6, --@ the climb is slowed by this share, so the first foot lands before the body goes up
			Margin = 0.3,
		},

		Held = 0.38, --@ How squarely the keys must point into the wall to go on
		Release = 0.12, --@ Seconds without that and it is over: a hold in reach is taken, or the body drops off
		Crest = 2.6, --@ The top this far above the root is gone over: just where the vault's hands have it at that speed
		Past = 0.7, --@ Studs the hands may pass a ledge with room on top before it is hung from after all
		Onward = 14, --@ Studs/s it goes into the vault with, of which `PullUp.Carry` is left on top
		Off = 4, --@ Studs/s out from the wall as a run with nowhere to go drops off

		Goal = {
			Interval = 0.06,
			Across = 6, --@ Studs to the side a ledge may be,
			Deep = 3, --@ and nearer or further than the face
			Facing = 0.6,
			Looks = 3, --@ Tops checked for room in one go
			Top = 5, --@ What room on top is worth, in studs across
			PerAcross = 1.2,
			PerUp = 0.3,
			Pull = 4, --@ Studs to the side the side keys ask for
		},

		Leap = {
			Best = 6, --@ Studs up to the hang the leap is made from
			Early = 0.5, --@ and how much before that it may go
			Either = 5, --@ From this near either foot will do
			Least = 2.4, --@ Studs run before it, at the start's best guess
			After = 0.2, --@ Seconds run before it
			Short = 1.5, --@ Any nearer and the hands take it without one
			Under = 4.5, --@ This near above it is run all the way,
			Beside = 1.5, --@ if it isn't further to the side than this
			Fresh = 0.1, --@ Space pressed later than this into the run leaps at once
		},
		Push = { --@ The foot each leap's clip leaves the wall from
			Up = "Right", Left = "Right", Right = "Left",
			Straight = 24, --@ Degrees off straight up that still count as up
			Lasts = 0.1, --@ Seconds a foot drives for
		},
	},

	Clips = {
		Run = "WallRun",
		Hang = "CatHang",
		HangFree = "CatHangOverhang",
		ShimmyLeft = "ClimbShimmyLeft",
		ShimmyRight = "ClimbShimmyRight",
		ShimmyLeftFree = "ClimbShimmyOverhangLeft",
		ShimmyRightFree = "ClimbShimmyOverhangRight",
	},
	Priority = Enum.AnimationPriority.Action3,
	Fade = 0.15,

	Torso = { --@ The body tips the way it is leaping, and a little into a slanted step
		Owner = "RootJointOwner",
		Name = "Climb",
		Cone = math.rad(55),
		ConeFade = math.rad(15),
		Least = 4,
		Rate = 12,
		Smooth = 20,
		Engage = 0.1,
		Release = 0.3,
		Step = math.rad(10),
		StepRate = 10,
	},

	Hands = { --@ The clip's own arm, turned at the shoulder until the hand is on the hold
		Spread = 0.6,
		Shift = 1.25, --@ Most studs a hand is moved
		Rate = 14,
		Take = 0.3,
	},

	View = { --@ The camera looks a little toward where the body is going
		Hold = "Climb", --@ Name the view is held under (`CameraHandler:HoldOffset`)
		Share = 0.25,
		Max = 1.8,
		In = 3.5,
		Out = 5,
	},
}
