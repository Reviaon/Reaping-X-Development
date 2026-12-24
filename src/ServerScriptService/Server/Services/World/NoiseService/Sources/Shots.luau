--[[@
	**Shots**: the bowstring where someone shoots, and the shot where it comes down
	- **Where it lands belongs to nobody,** so a listener goes to look there: an arrow or a thrown weapon can lead them away
]]
local Jloader = require("@game/ReplicatedStorage/JLoader")

local Maker = require("../Maker")

return function(noises)
	Jloader.GetService("RangedService").Fired:Connect(function(shooter: Model)
		local root = Maker.Root(shooter)

		if root then
			noises:Make("Shot", shooter, root.Position, 1)
		end
	end)

	Jloader.GetService("LandingService").Struck:Connect(function(position: Vector3, water: boolean)
		noises:Make(if water then "Splash" else "Impact", nil, position, if water then 0.4 else 1)
	end)
end
