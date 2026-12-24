--[[@
	**Glass**: a pane breaking, heard where the pane is and not where the shot came from
]]
local Jloader = require("@game/ReplicatedStorage/JLoader")

return function(noises)
	Jloader.GetService("GlassService").Broke:Connect(function(_: BasePart, point: Vector3)
		noises:Make("Glass", nil, point, 1)
	end)
end
