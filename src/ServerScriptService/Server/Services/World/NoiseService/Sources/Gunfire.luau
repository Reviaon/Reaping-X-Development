--[[@
	**Gunfire**: the retrieval carrier's guns, heard where the rounds come down
]]
local Jloader = require("@game/ReplicatedStorage/JLoader")

return function(noises)
	Jloader.GetService("RetrievalService").Shelled:Connect(function(position: Vector3)
		noises:Make("Gunfire", nil, position, 1)
	end)
end
