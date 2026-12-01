--[[@
	**Arrow**: one arrow for the quiver, from any model in `Storage.Models.Projectiles`
	- Spent arrows are these too, left where they land by `LandingService`
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Jloader = require("@game/ReplicatedStorage/JLoader")
local ProjectileService = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Combat/ProjectileService")

local Types = require("../Types")

local Arrow = {}

function Arrow.Items(): { string }
	local names: { string } = {}

	for _, model in ReplicatedStorage.Storage.Models.Projectiles:GetChildren() do
		table.insert(names, model.Name)
	end

	return names
end

function Arrow.Make(item: string): Types.Made?
	local template = ProjectileService.Template(item)
	if not template then return nil end

	return {
		Instance = template:Clone(),

		Give = function(player: Player): boolean
			return Jloader.GetService("QuiverService"):Take(player)
		end,
	}
end

return Arrow
