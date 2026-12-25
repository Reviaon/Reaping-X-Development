local Types = require("./Types")

return {
	Assets = { "Storage", "Particles", "MovementVFX", "Footstep" }, --@ Under ReplicatedStorage; one part of emitters per kind of ground
	Pebble = { "Storage", "Particles", "MovementVFX", "DashGroundDebree", "Ground" }, --@ Under ReplicatedStorage; the block every pebble is cut from
	Visuals = { "World", "Visuals" }, --@ Under Workspace; where pooled prints and pebbles live

	Kinds = { --@ Kind -> its part under `Assets`; a new kind is a new part and a line here
		Grass = "grass gray",
		Sand = "sand gray",
		Ground = "ground gray",
	},
	
	Fallback = "Ground", --@ Kind for any floor material not listed below
	Materials = { --@ Floor material -> kind
		[Enum.Material.Grass] = "Grass",
		[Enum.Material.LeafyGrass] = "Grass",
		[Enum.Material.Sand] = "Sand",
	},

	Legs = { "Left Leg", "Right Leg" }, --@ R6 limbs whose tips plant; a body without them is never watched
	Range = 120, --@ Studs from the camera characters get footsteps within
	MinSpeed = 2, --@ Studs/s across the floor a character must move for its feet to plant
	Still = { "IsSliding" }, --@ Character attributes, any one held, under which the feet don't step and start over once it ends; the slide rides the root higher than a stand, and the lowest leg point it left behind kept every later step from landing (Jae: no footsteps after a slide until stopping)
	StillGrace = 0.35, --@ Seconds after a `Still` status ends that the feet still don't step; the slide's clips blend out over 0.3 s and that blend reaches lower against the body than any stride, so steps started in it fell short again
	SwimStatus = "IsSwimming", --@ No prints while this is held (SwimHandler); other players' swims are told by their PlatformStanding state
	Airborne = 1, --@ Studs the lower foot of another player's body may be off the floor and still count as on the ground; their Humanoid's FloorMaterial isn't kept on this client
	Lift = 0.15, --@ Studs a foot's lowest edge must rise off the floor before its next touchdown counts, so one swing is one step (a walk lifts it ~0.25)
	Contact = 0, --@ Studs above the floor the lowest edge of a lifted foot plants at; raise it to sound a touch earlier
	Rise = 0.25, --@ Studs the leg must really have lifted, measured against the body rather than the floor, since its lowest point after the last step before it can step again; the floor changing under a foot (slats, ledges, props, gaps) no longer fakes a swing (Jae: steps spammed on uneven surfaces). A walk's swing peaks 0.5 above that point and its stance stays under 0.23
	Land = 0.15, --@ Studs above that lowest point, against the body, the leg must be back down within for a touchdown to count; a raised floor under a swinging leg no longer plants it (a walk touches down 0–0.1 above it)
	Stale = 1.2, --@ Seconds a lifted foot may wait to touch down before it starts over; catches the same stuck foot on other players, whose slide this client can't see (a sprint plants every 0.3 s)
	Rest = 0.12, --@ Fewest seconds between two steps of one foot, whatever the floor does
	Swing = { --@ Low swings that never reach `Lift`, as in the crouched bow walks
		Gap = 0.12, --@ Studs a foot must rise above the other foot to count as swinging
		Sink = 0.05, --@ Studs under the floor that swing may still peak
		Drop = 0.06, --@ Studs it falls from that peak to plant, when the peak is under `Contact`
		Rise = 0.1, --@ `Rise` for these low swings, which lift the leg less against the body (not yet measured on the crouched walks)
		When = { "IsCrouching", "Sneaking" }, --@ Character attributes, any one true, under which low swings count at all: the crouch, on its own client (`IsCrouching`) and as the server tells everyone (`StealthLibrary.Sneaking`). Standing on uneven floors, one foot reads higher than the other and faked low swings (Jae: step spam)
	},
	
	RayUp = 1, --@ Studs above a foot the floor probe starts
	RayDepth = 6, --@ Studs the floor probe reaches down
	Wet = 0.2, --@ Studs of water over a floor from which nothing dry comes off it: no puffs, prints or pebbles, no dust under a slide or a fallen body
	ColorAttribute = "FootstepColor", --@ Color3 attribute on a floor part that sets its print colour outright, over `Textures`

	Sounds = { --@ A step sound from the planted leg, picked by the ground's kind and the speed
		Kinds = { --@ Kind -> sound path the gait name is added to; a kind left out is silent. The takes are Sound instances under Storage.Sounds.Movement.FootstepsSfx.<Kind>.<Walk|Run> (place-only), tuned in Studio
			Grass = "Movement.FootstepsSfx.Grass",
			Sand = "Movement.FootstepsSfx.Sand",
			Ground = "Movement.FootstepsSfx.Stone",
		},
		RunSpeed = 22, --@ Studs/s across the floor a step counts as running (`.Run`), under it walking (`.Walk`)
		Mute = { "Running" }, --@ Roblox's default character sounds on the root, silenced on watched bodies so steps aren't doubled
	},

	PrintPool = 8, --@ Copies of each kind's part, used in turn, so a recolour never repaints prints still fading

	Marks = { --@ Faint footprints left in soft ground, sized to the planted leg's sole (an R6 foot is 1 × 1)
		Materials = { --@ Floor materials that keep a footprint; a new soft ground is a line here
			[Enum.Material.Sand] = true, --@ Includes the StylizedRock gravel paths (a Sand variant)
			[Enum.Material.Pebble] = true,
			[Enum.Material.Ground] = true,
			[Enum.Material.Mud] = true,
			[Enum.Material.Snow] = true,
			[Enum.Material.Salt] = true,
		},
		Scale = Vector2.new(1, 1), --@ Multiplies the leg's bottom: X across the foot, Y heel to toe
		Color = Color3.fromRGB(10, 10, 10), --@ Every print's colour, whatever the floor
		Transparency = 0.75, --@ How faint a fresh print is (1 = invisible)
		Hold = 4, --@ Seconds a print stays at full strength
		Fade = 3, --@ Seconds it then takes to fade out
		Roundness = 0.35, --@ Corner radius as a share of the sole, so it reads as a foot rather than a tile
		Thickness = 0.05, --@ Studs; the print is drawn on top of a part this thin
		Lift = 0.01, --@ Studs between the floor and the print's underside, against flicker
		PixelsPerStud = 32,
		Pool = 60, --@ Prints alive at once on this client; past it the oldest is reused
	},

	Pebbles = { --@ Tiny blocks kicked up behind a sprinting character's planted foot
		Speed = 22, --@ Studs/s across the floor that counts as sprinting (sprint walks at 30, a walk at most 16)
		Count = NumberRange.new(2, 3),
		Size = NumberRange.new(0.1, 0.22), --@ Studs per side
		Back = NumberRange.new(5, 9), --@ Studs/s flung back against the run
		Up = NumberRange.new(5, 8), --@ Studs/s flung up
		Spread = math.rad(30), --@ Most a pebble strays off straight behind
		Gravity = 70, --@ Studs/s² pulling them down; under the world's, so the arc reads
		Lifetime = 0.45, --@ Seconds a pebble lives
		Shrink = 0.15, --@ Seconds at the end it shrinks away
		Lift = 0.15, --@ Studs above the floor it starts
		Pool = 40,
		PoolGrowth = 20,
	},
} :: Types.Config
