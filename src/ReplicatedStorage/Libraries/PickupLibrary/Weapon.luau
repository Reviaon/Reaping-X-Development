--[[@
	**Weapon**: taken by a player who doesn't already carry that weapon in that tier
	- A different tier of a weapon they have is fine; they carry both
	- Nothing to `Watch`: clients check again whenever the tools a player has change
]]
local GearService = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Character/GearService")
local PickupConfig = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/PickupRules/Config")
local PickupTypes = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/PickupRules/Types")
local WeaponTiers = require("@game/ReplicatedStorage/Libraries/TierLibrary/WeaponTiers")

local function tierOf(from: Instance): string
	local tier = from:GetAttribute(WeaponTiers.Attribute)
	return if typeof(tier) == "string" then tier else WeaponTiers.Default
end

local function has(place: Instance?, weapon: unknown, tier: string): boolean
	for _, tool in GearService.Carried.Tools(place) do
		if GearService.Weapon(tool) == weapon and tierOf(tool) == tier then return true end
	end

	return false
end

return {
	Allowed = function(player: Player, offer: Instance): boolean
		local weapon = offer:GetAttribute(PickupConfig.Attributes.Item)
		local tier = tierOf(offer)

		return not has(player.Character, weapon, tier) and not has(player:FindFirstChildOfClass("Backpack"), weapon, tier)
	end,
} :: PickupTypes.Rule
