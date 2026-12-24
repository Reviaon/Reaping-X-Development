--[[@
	**Campfire**: put down from its Tool, as `Storage.Models.Placeables.Campfire`
]]
local Types = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/PlacementRules/Types")

return {
	Label = "Campfire", --@ The Tool's name in the hotbar
	Sink = 0.34, --@ Studs of the stones set into the ground
	Fuel = 240, --@ Seconds it burns; rain and a carrier's wash put it out sooner, and what is left burns once it is lit again
	Signal = "Signal", --@ `FireLibrary` look of the smoke that rises from it while it burns, seen by everybody from anywhere in the arena
} :: Types.Entry
