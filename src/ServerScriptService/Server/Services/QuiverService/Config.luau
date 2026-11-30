--[[@
	**Quiver config**: where quivers live, and how spent arrows land and are picked up
	- **Quivers:** each Model in `Storage.Models.Quivers` is a `GearService` model, worn by weapons that name it (`projectile.quiver`); a new quiver is a new model, no code
	  - `Arrows` holds its slots, `Arrow1` to `ArrowN`: how many there are is how many it carries, and the highest is drawn first
	  - `Bag` is the part that sways, and the arrows ride in it; every other part is fixed to the limb
]]
local Types = require("./Types")

return {
	Quivers = { "Storage", "Models", "Quivers" }, --@ Under ReplicatedStorage
	Bag = "Bag", --@ Part in each quiver its arrows ride in
	Arrows = "Arrows", --@ Folder in each quiver holding its arrow slots
	ArrowName = "Arrow", --@ Slot name, followed by its number
	Sway = { Bag = "Quiver", Arrow = "Arrow" }, --@ `GearHandler` profiles that move each on the wearer's own client

	PickupFolder = { "World", "Visuals" }, --@ Under Workspace; arrows and footsteps already ignore it
	Unstickable = { --@ Under Workspace; a landing arrow passes through anything in these
		{ "World", "Live" },
		{ "World", "Corpses" },
		{ "World", "Visuals" },
	},

	Step = 1 / 30, --@ Seconds of flight each landing raycast covers
	MaxFlight = 8, --@ Seconds a shot is followed, past its `max_range`, so an arrow that flies out of sight still comes down somewhere
	Settle = 0.5, --@ Seconds after landing before the arrow can be picked up, so the shooter's hit report arrives first
	Lifetime = 300, --@ Seconds an arrow lies in the world

	LodgeTime = 10, --@ Seconds an arrow stays in a living victim before it falls beside them; as long as it shows there
	DeathDelay = 1.5, --@ Seconds after its victim dies that it falls
	DropScatter = 1.5, --@ Most studs to the side a falling arrow lands
	DropUp = 3, --@ Studs above the victim the ground is looked for from
	DropDepth = 200, --@ Studs down it is looked for
	DropLift = 0.15, --@ Studs a fallen arrow lies above the ground

	Prompt = {
		Action = "Pick up",
		Object = "Arrow",
		Reach = 8, --@ Studs
		Slack = 4, --@ Extra studs the server allows for lag
		Hold = 0, --@ Seconds the key is held
	},
} :: Types.Config
