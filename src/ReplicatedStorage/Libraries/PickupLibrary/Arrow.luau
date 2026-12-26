--[[@
	**Arrow**: taken by a player wearing a quiver with room in it
]]
local AmmoService = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Combat/AmmoService")
local PickupTypes = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/PickupRules/Types")

local ATTRIBUTES = AmmoService.Config.Attributes

return {
	Watch = { ATTRIBUTES.Count, ATTRIBUTES.Capacity }, --@ Character attributes `Allowed` reads; clients check again when one changes

	Allowed = function(player: Player): boolean
		return AmmoService.CanTake(player.Character)
	end,

	Refusal = function(player: Player): PickupTypes.Refusal?
		local count = AmmoService.Count(player.Character)
		local capacity = AmmoService.Capacity(player.Character)

		return if count and capacity then { Text = "Quiver full", Count = `{count}/{capacity}` } else nil
	end,
} :: PickupTypes.Rule
