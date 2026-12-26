--[[@
	**Supply**: taken by a player with room for one more of it (`SupplyLibrary`)
]]
local PickupConfig = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/PickupRules/Config")
local PickupTypes = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/PickupRules/Types")
local SupplyRules = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Character/SupplyRules")

local function itemOf(offer: Instance): string?
	local name = offer:GetAttribute(PickupConfig.Attributes.Item)
	return if typeof(name) == "string" then name else nil
end

return {
	Watch = { SupplyRules.Config.Changed }, --@ Character attributes `Allowed` reads; clients check again when one changes

	Allowed = function(player: Player, offer: Instance): boolean
		local name = itemOf(offer)
		return name ~= nil and SupplyRules.Room(player, name) > 0
	end,

	Refusal = function(player: Player, offer: Instance): PickupTypes.Refusal?
		local name = itemOf(offer)
		local supply = SupplyRules.Entry(name)

		return if name and supply then { Text = "Pack full", Count = `{SupplyRules.Count(player, name)}/{supply.Carry}` } else nil
	end,
} :: PickupTypes.Rule
