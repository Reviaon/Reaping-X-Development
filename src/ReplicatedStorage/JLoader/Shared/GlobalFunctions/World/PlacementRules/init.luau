--[[@
	**PlacementRules**: what can be put down and where, read the same way by the server and the placing client
	- **Placeables** are modules in `Libraries/PlaceableLibrary` (`Types.Entry`), each putting down a Model of the same name in `Storage.Models.Placeables`
	- **Holding one** is a Tool marked with `Config.Attribute` (the placeable) and `GearService.Config.Item`; `Held` finds it
	- **Base** is the frame at the bottom centre of the footprint, `Sink` studs up the model, so that much of it stands in the ground; `Pivot` and `BaseOf` convert to and from the model's pivot
	- **Problem** says why a pose won't do, or nil when it fits: too steep, out of reach, nothing under it, in water, or its box runs into something that collides
]]
local GearConfig = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Character/GearService/Config")

local Config = require("@self/Config")
local Fit = require("@self/Fit")
local Library = require("@self/Library")
local Pose = require("@self/Pose")
local Types = require("@self/Types")

local PlacementRules = { Config = Config }

PlacementRules.Spec = Library.Spec
PlacementRules.Names = Library.Names
PlacementRules.Template = Library.Template
PlacementRules.Footprint = Pose.Footprint
PlacementRules.Base = Pose.Base
PlacementRules.Pivot = Pose.Pivot
PlacementRules.BaseOf = Pose.BaseOf
PlacementRules.Surface = Fit.Surface

function PlacementRules.Held(character: Model): (Tool?, string?)
	for _, child in character:GetChildren() do
		if not child:IsA("Tool") or child:GetAttribute(GearConfig.Item) ~= Config.Item then continue end

		local name = child:GetAttribute(Config.Attribute)

		if typeof(name) == "string" and Library.Spec(name) then
			return child, name
		end
	end

	return nil, nil
end

function PlacementRules.Problem(name: string, pivot: CFrame, from: Vector3?, slack: number?): Types.Problem?
	local spec = Library.Spec(name)
	local template = Library.Template(name)
	if not spec or not template then return "Missing" end

	local footprint = Pose.Footprint(template)

	return Fit.Problem(spec, footprint, Pose.BaseOf(pivot, footprint), from, slack)
end

return PlacementRules
