local Types = require("./Types")

return {
	Delay = 6, --@ Seconds after a tribute dies before the helicopter is sent for them

	Sky = { --@ Whether a stretcher can reach the body, and how high the helicopter must hover
		Shaft = 2.5, --@ Studs radius of the open column the stretcher needs straight above the body
		Height = 400, --@ Studs looked up from the body for cover
		Rotor = 16, --@ Studs round the hover point checked for anything under the rotor (canopy, rocks)
		Clearance = 14, --@ Studs above the highest thing under the rotor its skids stay
		Hover = 30, --@ Least studs above the body its skids hover; low enough for the rotor wash to push the foliage under it (Jae)
		MaxCable = 150, --@ Studs of cable the stretcher has; a body deeper below the hover than this is left
		Pass = { "WindGrass", "WindFoliage", "Water" }, --@ CollectionService tags a stretcher goes straight through (grass, flowers, bushes, water); a body in water is collected (Jae)
		SeeThrough = 0.95, --@ Parts at least this transparent don't count as cover
		Hops = 24, --@ Most pass-through parts one look skips before it gives up and counts as covered
		Ignore = { { "World", "Live" }, { "World", "Corpses" }, { "World", "Visuals" } }, --@ Under Workspace: never cover
	},

	Route = { --@ Where it comes from and goes, and how fast
		Approach = 520, --@ Studs out along the ground it appears
		Cruise = 150, --@ Studs above the hover it appears and flies in at
		Speed = 55, --@ Studs a second it cruises at
		Ease = 1.35, --@ How much longer than straight cruising the eased flight in or out takes
		Settle = 2.5, --@ Seconds it steadies over the body before lowering
		LowerSpeed = 9, --@ Studs a second the stretcher goes down
		Grab = 1.6, --@ Seconds the stretcher waits on the ground while the body is loaded
		RaiseSpeed = 11, --@ Studs a second it comes back up
		Stow = 1.2, --@ Seconds before it leaves once the stretcher is in
		Leave = 900, --@ Studs out along the ground it flies before it is gone
		Climb = 260, --@ Studs it climbs on the way out
	},

	Grace = 0.5, --@ Seconds after the grab before the server's body goes, so every client has copied it first
} :: Types.Config
