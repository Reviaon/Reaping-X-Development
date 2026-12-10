--[[@
	**Quiver config**: where quivers live, and what a spent arrow becomes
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

	Pickup = "Arrow", --@ The `PickupService` kind a spent arrow is left as (`LandingService` does the landing)
	Lifetime = 300, --@ Seconds one lies in the world
} :: Types.Config
