--[[@
	**General Case**: one random support item; support items have no tiers
	- Each content is a kind and item from `PickupService.Kinds`; `Weight` is how often it comes out against the others
]]
local Types = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/PickupRules/Types")

return {
	Label = "General Case",
	Model = "GeneralCase", --@ In `Storage.Models.Cases`

	Contents = {
		{ Kind = "Weapon", Item = "Torch", Weight = 3 },
		{ Kind = "Placeable", Item = "Campfire", Weight = 3 },
		{ Kind = "Placeable", Item = "BasicTent", Weight = 2 },
		{ Kind = "Placeable", Item = "ReinforcedTent", Weight = 1 },
	},
} :: Types.Case
