--[[@
	**Weapon Case**: one random rigged weapon, in a tier rolled by `WeaponTiers` weights
	- Without an `Item`, any of the kind's items can come out, sharing its `Weight`
]]
local Types = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/PickupRules/Types")
local WeaponTiers = require("@game/ReplicatedStorage/Libraries/TierLibrary/WeaponTiers")

local tiers: { [any]: number } = {}

for name, tier in WeaponTiers.Tiers do
	tiers[name] = tier.Weight
end

return {
	Label = "Weapon Case",
	Model = "GeneralWeaponCase", --@ In `Storage.Models.Cases`

	Contents = {
		{ Kind = "Weapon", Roll = { [WeaponTiers.Attribute] = tiers } },
	},
} :: Types.Case
