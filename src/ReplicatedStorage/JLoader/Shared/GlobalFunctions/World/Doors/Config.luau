--[[@
	**Doors config**: the tag and attributes the server writes a door's swing to
	- One swing per leaf (a door panel): round `Hinge`, from `From` to `To` degrees, over `Seconds` from server time `Start`; 0 degrees is shut
]]
local Types = require("./Types")

return {
	Tag = "SwingDoor", --@ CollectionService tag on every leaf that has swung
	Attributes = {
		Hinge = "DoorHinge", --@ CFrame: the hinge's line up the leaf's edge, the leaf running along its -Z when shut
		From = "DoorFrom", --@ Degrees it starts at
		To = "DoorTo", --@ Degrees it ends at
		Start = "DoorStart", --@ Server time it starts
		Seconds = "DoorSeconds", --@ Seconds it takes
		Shut = "DoorShut", --@ On each of the leaf's parts: its CFrame when shut
		Handle = "DoorHandle", --@ Vector3 against the hinge: where a hand goes to push it
	},
	Prompt = "DoorPrompt", --@ CollectionService tag on every door's prompt; it's somewhere inside its leaf
	Shove = 0.7, --@ How a swing speeds up: 1 is even at both ends, lower is thrown into motion and eases to rest
	Settle = 0.3, --@ Seconds a client keeps drawing a swing after it ends, before leaving the leaf to the server's pose
} :: Types.Config
