--[[@
	**Sheathe config**: where sheathes live, and how they're read
	- **Sheathes:** each Model in `Storage.Models.Sheathes` is a `GearService` model named after its weapon; a weapon without one isn't shown while stowed. A new sheathe is a new model, no code
	  - `Weapon` is the weapon's rig mesh, placed where it's worn. Every tier hangs from it the way it sits in the hand, so any tier's model can stand in for it
	  - `Slot` attribute (optional): weapons naming the same one take turns in it. Without it a weapon always shows, overlapping whatever else is there
	  - `Sway` attribute: the `GearHandler` profile that moves it; without one it stays still
]]
local Types = require("./Types")

return {
	Sheathes = { "Storage", "Models", "Sheathes" }, --@ Under ReplicatedStorage
	Weapon = "Weapon",
	SlotAttribute = "Slot",
	SwayAttribute = "Sway",

	Sheathed = "Sheathed", --@ Model inside the character holding every sheathed weapon
	Prefix = "Sheathed", --@ Worn part names, followed by the weapon's, so nothing looking for the held weapon finds one
} :: Types.Config
