--[[@
	**Arrow**: taken by a player wearing a quiver with room in it
]]
local AmmoService = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Combat/AmmoService")
local PickupTypes = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/PickupRules/Types")

local ATTRIBUTES = AmmoService.Config.Attributes

return {
	Watch = { ATTRIBUTES.Count, ATTRIBUTES.Capacity }, --@ Character attributes `Allowed` reads; clients check again when one changes

	Allowed = function(player: Player): boolean
		return AmmoService.CanTake(player.Character) --@ test
	end,
} :: PickupTypes.Rule
