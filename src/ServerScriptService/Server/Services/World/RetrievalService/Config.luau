local Types = require("./Types")

return {
	Delay = 6, --@ Seconds after a tribute dies before the helicopter is sent for them

	Sky = { --@ Whether the claw can reach the body, and how high the helicopter must hover
		Shaft = 2.5, --@ Studs radius of the open column the claw needs straight above the body
		Height = 400, --@ Studs looked up from the body for cover
		Under = { --@ What it stays clear of (canopy, rocks): its belly at least `Clearance` studs above the highest thing within `Radius` of the hover point
			{ Radius = 24, Clearance = 15 }, --@ The hull
			{ Radius = 46, Clearance = 7 }, --@ The wings, which sit about 8 studs above the belly
		},
		Hover = 30, --@ Least studs above the body its belly hovers; low enough for the rotor wash to push the foliage under it (Jae)
		MaxCable = 300, --@ Studs of cable the claw has; a body deeper below the hover than this is left
		Pass = { "WindGrass", "WindFoliage", "Water" }, --@ CollectionService tags the claw goes straight through (grass, flowers, bushes, water); a body in water is collected (Jae)
		SeeThrough = 0.95, --@ Parts at least this transparent don't count as cover
		Hops = 24, --@ Most pass-through parts one look skips before it gives up and counts as covered
		Ignore = { { "World", "Live" }, { "World", "Corpses" }, { "World", "Visuals" } }, --@ Under Workspace: never cover
	},

	Route = { --@ Where it comes from and goes, and how fast
		Shell = { --@ It comes out of the arena's border and leaves back through it (Jae: the arena is an illusion); from the side of the border nearest the body
			Spread = 55, --@ Degrees either side of straight out from the arena's middle through the body that it comes in from, and leaves toward (each picked on its own)
			Middle = 50, --@ Studs from the arena's middle within which a body has no nearest side, so any direction is picked
			Rise = 0.29, --@ Studs it comes through the border above the hover per stud of ground between them
			Least = 90, --@ Fewest studs above the hover it comes through
			Most = 320, --@ Most
			In = { Rise = 0.2, Least = 80, Most = 190 }, --@ The same three for the way in, lower, so it is down on the treetops sooner
			Runway = 480, --@ Studs of ground from the border to the body it needs to come in fast; from a body nearer than that it picks a side further round
			Beyond = 60, --@ Studs outside the border it starts and finishes, so it is seen passing all the way through
		},
		Approach = 520, --@ Without a border: studs out along the ground it appears
		Cruise = 150, --@ Without a border: studs above the hover it appears and flies in at
		Speed = 55, --@ Studs a second it cruises at on the way out
		Longest = 24, --@ Most seconds of straight cruising out; from far across a big arena it flies faster to keep to it
		Ease = 1.35, --@ How much longer than straight cruising the eased flight out takes
		Settle = 3, --@ Seconds it steadies over the body before lowering
		Open = 1.8, --@ Seconds the hatch doors take to swing open before the claw comes down
		LowerSpeed = 6.5, --@ Studs a second the claw goes down
		Grab = 2, --@ Seconds the claw stays on the ground while its jaws shut round the body
		RaiseSpeed = 6.5, --@ Studs a second it comes back up
		LongestHaul = 10, --@ Most seconds the claw takes either way; from a high hover it goes faster to keep to it
		Shut = 1.6, --@ Seconds the hatch doors take to shut once the claw is in
		Stow = 0.6, --@ Seconds before it leaves once they are shut
		Leave = 900, --@ Without a border: studs out along the ground it flies before it is gone
		Climb = 260, --@ Without a border: studs it climbs on the way out
	},

	RunIn = { --@ Where it goes on the way in (how fast and how hard it flies it is `Carrier.Config.Approach`): it weaves out, dives onto the treetops and skims them, tears past beside the body, then hauls right round it in a turn that tightens as it slows, into the hover: all of that close enough to be seen from the ground; laid over whatever is really there
		Hook = NumberRange.new(150, 205), --@ Degrees it turns through round the body at the end
		Radius = NumberRange.new(58, 145), --@ Studs that turn is round, from where it stops back to where it starts; smaller banks harder
		Weave = NumberRange.new(0.05, 0.12), --@ Share of the run before that it swings out to one side
		Tries = { 1, 0.6, 0.2 }, --@ How much of the hook and weave it tries, either side: it takes the way that keeps it lowest near the body
		Spacing = 36, --@ Studs between the points it is laid out in
		Footprint = Vector3.new(92, 1, 60), --@ Studs across and along that must clear what is under it
		Look = 900, --@ Studs above the hover it looks down from for that
		Clear = 22, --@ Studs its belly skims over the highest thing under it (treetops, rocks, water)
		Rim = 24, --@ Points at the start whose highest ground it comes out of the border level with or above, so it dives in over a ridge and never climbs one
		Dive = 0.36, --@ Studs it comes down per stud flown, from the border
		Climb = 0.25, --@ And up to the hover, if that is higher
		Steepest = { 0.5, 0.8, 1.2, 1.8 }, --@ Most it climbs (the first) to clear what is ahead, and drops; it only drops steeper than the first beside a cliff it would otherwise reach the body too high over
		Sink = 7, --@ Studs above its hover it still is a moment before it stops
		Margin = 55, --@ Studs inside the border it must stay once it is through
		Outside = 6, --@ Points at the start that rule leaves out
		Close = 10, --@ Points at the end it is wanted low over, where it is seen from the ground
		Stray = 10, --@ How much worse a stud outside the margin, or too high at the end, is than a stud flown higher there
		Plain = 70, --@ And how many studs higher it would rather be than fly straight in with no hook at all
	},

	Turret = { --@ Shooting it is a BAD idea (Jae): it can't be shot down, and its guns answer whoever did without ever letting up, until they die, get out of reach or it has flown; nobody else is ever fired on
		Range = 260, --@ Studs it can reach them at
		Memory = math.huge, --@ Seconds after someone's last hit on it before it lets them go; huge is never
		Warn = 1, --@ Seconds from turning on someone to the first round, while the guns swing round
		Interval = 0.11, --@ Seconds between rounds, with no pause ever; behind cover it hammers the cover
		Damage = 5, --@ Each round that lands; it passes through anyone who can't be hit (a roll, a dodge)
		Spread = { From = 7, To = 2, Over = 2.5 }, --@ Studs round them its rounds scatter: wide at first, walking onto them over this many seconds
		Lead = 0.8, --@ Share of their movement it aims ahead of; at 1 running straight doesn't help, so they have to keep turning
		Girth = 1.6, --@ Studs from the middle of them a round can pass and still land
		Dive = 5, --@ Studs under water a round still reaches, so diving deeper hides them
		Ignore = { "Live", "Corpses" }, --@ Under Workspace.World: never cover; nor is glass, which its rounds break
	},

	Flat = 0.4, --@ How level (0 upright, 1 lying flat) the body's spine must be for the claw to line up along it; more upright and it lines up with the shoulders
	Grace = 0.5, --@ Seconds after the grab before the server's body goes, so every client has copied it first
} :: Types.Config
