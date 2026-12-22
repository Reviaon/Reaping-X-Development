--[[@
	**Placeable**: anything in `Libraries/PlaceableLibrary` (tents, campfires), lying as the model it puts down
	- Taking it puts its Tool in the backpack; holding that Tool shows where it would go, and clicking puts it there (`PlacementService`)
	- A fire lies unlit until it is put down
]]
local Jloader = require("@game/ReplicatedStorage/JLoader")
local Fire = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Fire")
local PlacementRules = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/PlacementRules")

local Types = require("../Types")

local Placeable = {}

function Placeable.Items(): { string }
	local names: { string } = {}

	for _, name in PlacementRules.Names() do
		if PlacementRules.Template(name) then
			table.insert(names, name)
		end
	end

	return names
end

function Placeable.Make(item: string): Types.Made?
	local spec = PlacementRules.Spec(item)
	local template = PlacementRules.Template(item)
	if not spec or not template then return nil end

	return {
		Instance = Fire.Strip(template:Clone()),
		Label = spec.Label,

		Give = function(player: Player): boolean
			local backpack = player:FindFirstChildOfClass("Backpack")
			if not backpack then return false end

			local tool = Jloader.GetService("PlacementService"):Tool(item)
			if not tool then return false end

			tool.Parent = backpack

			return true
		end,
	}
end

return Placeable
