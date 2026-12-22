--[[@
	**Opening config**: how a tribute room is laid out, how long its scene takes, and the attributes the server writes it to
	- **A room** is a model named `Room`, holding the parts at `Paths`
	  - `Door` swings round the platform's middle to `DoorEnd`
	  - `Piston` grows along its X axis under `Platform`, by exactly as far as the platform has risen
	  - `Example` is a rig marking where the tribute stands and which way they face; it's removed in play
	- **Times** run one after another from the scene's start: the glass closes, a pause, then the rise
]]
local Types = require("./Types")

return {
	Room = "TributeRoom", --@ Name of every tribute room's model
	Tag = "TributeRoom", --@ CollectionService tag on every room the server has set up
	Status = "InOpening", --@ `StatusLibrary` entry a tribute holds from being placed to being let go

	Paths = { --@ Under the room
		Door = { "RoomBody", "GlassOpen" },
		DoorEnd = { "RoomBody", "GlassClose" },
		Piston = { "RoomBody", "Piston" },
		Platform = { "Platform", "Platform" },
		PlatformEnd = { "Platform", "PlatformEndPosition" },
		Example = { "PlacementExample" },
	},

	Times = {
		Close = 1.8, --@ Seconds the glass takes to close
		Seal = 1.2, --@ Seconds between the glass closing and the platform moving
		Rise = 14, --@ Seconds the platform takes to reach the top
	},
	Ease = 0.2, --@ Share of the rise spent getting up to speed, and again slowing to a stop; steady between

	Attributes = { --@ On the room
		Start = "OpeningStart", --@ Server time the glass starts closing; unset while the room waits
		Rider = "OpeningRider", --@ UserId of the tribute standing in it
		Times = { Close = "OpeningClose", Seal = "OpeningSeal", Rise = "OpeningRise" },
		Rest = { --@ Where each part sits before the scene, and where it ends up
			DoorFrom = "OpeningDoorFrom",
			DoorTo = "OpeningDoorTo",
			PlatformFrom = "OpeningPlatformFrom",
			PlatformTo = "OpeningPlatformTo",
			PistonFrom = "OpeningPistonFrom",
			PistonSize = "OpeningPistonSize",
			Stand = "OpeningStand",
		},
	},
	Rim = 4.5, --@ Studs left to rise when a tribute's eyes reach the tube's rim (their eye height). The drawn lake is hidden from them until then, so it never cuts through the tube
	Face = 26, --@ Studs left to rise when the view starts turning back to the room's facing; it's there by `Rim`, whatever they were looking at
	Settle = 0.5, --@ Seconds a client keeps drawing a finished rise before leaving the room to the server's end state
} :: Types.Config
