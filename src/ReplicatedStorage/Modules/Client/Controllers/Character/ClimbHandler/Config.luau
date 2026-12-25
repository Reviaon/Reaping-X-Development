local FallLibrary = require("@game/ReplicatedStorage/Libraries/CharacterLibrary/FallLibrary")

--@ Distances are studs, rates a second, times seconds. The clips' own numbers (frames, `Path` modules) are what they were animated to: change those and the hands miss the holds
return {
	Status = "IsClimbing",
	RotateStatus = "NoRotate",
	SpentStatus = "JumpSpent", --@ Held after a vault until its key is let go, so it doesn't jump off the top as well

	Refused = { --@ Nothing is grabbed under these
		"IsSwimming", "IsRagdolled", "IsStunned", "GuardBroken", "IsAttacking", "IsBlocking", "IsAiming", "IsDiving", "IsSliding",
		"IsLandRolling", "IsLanding", "IsTackling", "IsPushing", "IsSprintPushing", "IsCarrying", "IsPlacing", "IsGettingUp", "IsEngulfed", "InPairScene", "InOpening",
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
		},
		Reach = 7, --@ How far ahead a face is looked for in the air
		Lead = 0.2, --@ Seconds of travel added to that
		Fan = { 0, 35, -35 }, --@ Degrees either side of the way the keys point
		Heights = { -3, 0.5, 3, 5.5, 8 }, --@ Above the root. Straight ahead and highest is read first, since a jump leaves little time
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

	Catch = { --@ Taking a ledge out of the air: a key held toward it, and the hands near enough
		Low = 1, --@ Least a ledge may be above the root
		High = 4.2, --@ and most
		Across = 2.7,
		Facing = 0.4, --@ How squarely the keys must point at it
		Rise = 6, --@ Not while still going up faster than this: a jump that clears the ledge should
		Fall = 46, --@ Nor while falling faster: about 5 studs of drop, past which nobody's hands hold
		Lockout = 0.35, --@ The hold just lost can't be caught again for this long
		LetGo = 0.45, --@ Nothing is caught this soon after letting go on purpose
		Give = 0.45, --@ Studs the view gives as the weight comes onto the hands, at the fastest catch
	},

	LetGo = { Enum.KeyCode.C, Enum.KeyCode.ButtonB },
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

	Clips = {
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
