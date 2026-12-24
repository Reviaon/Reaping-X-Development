--[[@
	**Building**: putting up a tent, a campfire or anything else that is placed
]]
local Jloader = require("@game/ReplicatedStorage/JLoader")

local Maker = require("../Maker")

return function(noises)
	Jloader.GetService("PlacementService").Placed:Connect(function(player: Player)
		local character = player.Character
		local root = Maker.Root(character)

		if root then
			noises:Make("Building", character, root.Position, 1)
		end
	end)
end
