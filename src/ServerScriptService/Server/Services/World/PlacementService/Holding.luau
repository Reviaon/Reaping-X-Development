local GearService = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Character/GearService")
local PlacementRules = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/PlacementRules")

local Holding = {}

local function refresh(player: Player)
	local character = player.Character
	if not character then return end

	local tool = PlacementRules.Held(character)
	character:SetAttribute(PlacementRules.Config.Status, if tool then true else nil)
end

function Holding.Follow()
	GearService.Carried.Follow(refresh)
end

return Holding
