--[[@
	**Tiers**: the tier a weapon ends up as, and the model that tier swaps onto its rig (nil for the rig's own mesh)
	- A tier the weapon has no model for falls back to the default, then to the rig's own
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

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

function Tiers.Resolve(weapon: string, requested: any): (string, BasePart?)
	for _, tier in { requested, WeaponTiers.Default } do
		if typeof(tier) ~= "string" or not WeaponTiers.Tiers[tier] then continue end

		local model = modelOf(weapon, tier)

		if model or tier == WeaponTiers.Native then return tier, model end
	end

	return WeaponTiers.Native, nil
end

return Tiers
