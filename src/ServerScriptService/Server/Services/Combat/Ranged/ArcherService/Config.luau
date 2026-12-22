local Types = require("./Types")

return {
	Attribute = "Archer", --@ Set to the mode's name on an NPC this service runs; `DummyService` leaves those alone
	Default = "Miss",
	Weapon = "Bow",
	Range = 300, --@ Studs away a player is still shot at
	Hold = 0.3, --@ Seconds held at full draw before loosing
	Blocked = 0.25, --@ Seconds between looks while something solid is in the way at full draw

	Shoulder = 0.5, --@ Studs over the root the arms pitch about
	Muzzle = Vector3.new(-0.46, 1.18, -4.13), --@ Where the arrow's tip is at full draw with the arms level, from the root (measured)
	Yaw = 18.4, --@ Degrees the held arrow points left of where the body faces
	Pitch = 4.2, --@ Degrees it already points up

	Responsiveness = 25,
	Facing = "@archer_facing",

	Modes = {
		Miss = { --@ Past the head, never hurting: right and up of it in studs, in turn, so near and far, each side and overhead are all heard
			Harmless = true,
			Passes = {
				Vector2.new(3.5, 0.6),
				Vector2.new(-3.5, 0.6),
				Vector2.new(0, 2.6),
				Vector2.new(7, 1),
				Vector2.new(-7, 1),
				Vector2.new(11, 1.5),
				Vector2.new(-2.8, 1.4),
				Vector2.new(2.8, 1.4),
			},
		},
		Hit = { --@ At the chest, with real damage
			Harmless = false,
			Passes = { Vector2.new(0, -1.5) },
		},
		Fire = { --@ The same, with burning arrows
			Harmless = false,
			Lit = true,
			Passes = { Vector2.new(0, -1.5) },
		},
	},
} :: Types.Config
