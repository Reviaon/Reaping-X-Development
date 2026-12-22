--[[@
	**Tiers**: the tier a weapon ends up as, and the model that tier swaps onto its rig (nil for the rig's own mesh)
	- A `plain` weapon has none: it is always its rig's own mesh, at the default tier's damage
	- A tier the weapon has no model for falls back to the default, then to the rig's own
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CombatConfig = require("@game/ReplicatedStorage/Modules/Client/Controllers/Character/CombatHandler/Config")
local WeaponTiers = require("@game/ReplicatedStorage/Libraries/TierLibrary/WeaponTiers")

local Config = require("./Config")

local Tiers = {}

local function modelOf(weapon: string, tier: string): BasePart?
	local found: Instance? = ReplicatedStorage

	for _, segment in Config.Models do
		found = found and found:FindFirstChild(segment)
	end

	local folder = found and found:FindFirstChild(weapon)
	local model = folder and folder:FindFirstChild(tier)

	return if model and model:IsA("BasePart") then model else nil
end

function Tiers.Has(weapon: string): boolean
	local data = CombatConfig.WeaponConfig[weapon]
	return not (data and data.plain)
end

function Tiers.Resolve(weapon: string, requested: any): (string, BasePart?)
	if not Tiers.Has(weapon) then return WeaponTiers.Default, nil end

	for _, tier in { requested, WeaponTiers.Default } do
		if typeof(tier) ~= "string" or not WeaponTiers.Tiers[tier] then continue end

		local model = modelOf(weapon, tier)

		if model or tier == WeaponTiers.Native then return tier, model end
	end

	return WeaponTiers.Native, nil
end

return Tiers
