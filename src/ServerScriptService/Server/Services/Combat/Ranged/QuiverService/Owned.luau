local CombatConfig = require("@game/ReplicatedStorage/Modules/Client/Controllers/Character/CombatHandler/Config")
local GearService = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Character/GearService")

local Owned = {}

local function firstIn(place: Instance?): string?
	for _, tool in GearService.Carried.Tools(place) do
		local data = CombatConfig.WeaponConfig[GearService.Weapon(tool)]
		local name = data and data.projectile and data.projectile.quiver

		if typeof(name) == "string" then return name end
	end

	return nil
end

function Owned.Quiver(player: Player, character: Model): string?
	return firstIn(character) or firstIn(player:FindFirstChildOfClass("Backpack"))
end

return Owned
