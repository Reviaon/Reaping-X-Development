local GearConfig = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Character/GearService/Config")
local PlacementRules = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/PlacementRules")

local Tool = {}

function Tool.Make(name: string): Tool?
	local spec = PlacementRules.Spec(name)

	if not spec or not PlacementRules.Template(name) then
		warn(`[PlacementService] No placeable "{name}" (or no model for it in Storage.Models.Placeables)`)
		return nil
	end

	local tool = Instance.new("Tool")
	tool.Name = spec.Label
	tool.RequiresHandle = false
	tool.CanBeDropped = false

	if spec.Icon then
		tool.TextureId = spec.Icon
	end

	tool:SetAttribute(GearConfig.Item, PlacementRules.Config.Item)
	tool:SetAttribute(PlacementRules.Config.Attribute, name)

	return tool
end

return Tool
