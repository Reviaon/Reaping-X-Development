--[[@
	**Weapon**: any weapon in `WeaponsLibrary` with a rig, lying in its tier's mesh
	- `Items` leaves out `plain` weapons (the torch), so no Weapon Case rolls one; a case can still name one
	- **Detail:** `Tier`; without one it's the default tier
	- Taking it puts the weapon's Tool in the backpack, so it goes on the body like any stowed weapon
]]
local CombatConfig = require("@game/ReplicatedStorage/Modules/Client/Controllers/Character/CombatHandler/Config")
local ServerController = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Controllers/ServerController")
local WeaponModelService = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Character/WeaponModelService")
local WeaponTiers = require("@game/ReplicatedStorage/Libraries/TierLibrary/WeaponTiers")

local Types = require("../Types")

local Weapon = {}

function Weapon.Items(): { string }
	local names: { string } = {}

	for name, data in CombatConfig.WeaponConfig do
		if data.Rig and not data.plain then
			table.insert(names, name)
		end
	end

	return names
end

function Weapon.Make(item: string, details: Types.Details): Types.Made?
	local data = CombatConfig.WeaponConfig[item]
	if not data or not data.Rig then return nil end

	local requested = details[WeaponTiers.Attribute]
	local tier = WeaponModelService.Tier(item, requested)
	local piece = WeaponModelService.Build(item, tier)
	if not piece then return nil end

	if requested ~= nil and requested ~= tier and not data.plain then
		warn(`[PickupService] {item} has no "{requested}" tier, so this one is {tier}`)
	end

	return {
		Instance = piece,
		Label = WeaponModelService.Label(item, tier),
		Details = { [WeaponTiers.Attribute] = tier },

		Give = function(player: Player): boolean
			local backpack = player:FindFirstChildOfClass("Backpack")
			if not backpack then return false end

			local tool, problem = ServerController.CharacterProfile.BuildWeaponTool(item, tier)

			if not tool then
				warn(`[PickupService] {problem}`)
				return false
			end

			tool.Parent = backpack

			return true
		end,
	}
end

return Weapon
