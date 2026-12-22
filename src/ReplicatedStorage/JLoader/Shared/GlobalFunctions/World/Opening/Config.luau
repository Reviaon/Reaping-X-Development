--[[@
	**Opening config**: how a tribute room is laid out, how long its scene takes, and the attributes the server writes it to
	- **A room** is a model named `Room`, holding the parts at `Paths`
	  - `Door` swings round the platform's middle to `DoorEnd`
	  - `Piston` grows along its X axis under `Platform`, by exactly as far as the platform has risen
	  - `Example` is a rig marking where the tribute stands and which way they face; it's removed in play
	- **Times** run one after another from the scene's start: the glass closes, a pause, then the rise
	- **Reveal** follows the rise: first person at the top, then the camera pulls slowly back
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
	Face = 26, --@ Studs left to rise when the view starts turning back to the room's facing; it's there by `Rim`, whatever they were looking at, and stays there until `Reveal` starts
	Reveal = { --@ The shot at the top: the camera pulls back out of the tribute's eyes to their own zoom
		Delay = 0.8, --@ Seconds held in first person at the top before it starts
		Time = 6, --@ Seconds it takes
		Tilt = 9, --@ Degrees it leans down on the way, lifting the camera over the tribute; the view is left there
		Fov = 8, --@ Degrees the view widens by in the middle of it
		Lift = 2.4, --@ Studs it rises over the tribute's head before going back, so it clears the head, bow and quiver
		Free = 5.6, --@ Seconds after reaching the top the tributes are let go, as the shot settles
	},
	Settle = 0.5, --@ Seconds a client keeps drawing a finished rise before leaving the room to the server's end state
} :: Types.Config
