local StylizedWater = require("@game/ReplicatedStorage/Utilities/StylizedWater")
local Config = require("./Config")

local Stylized = {}

function Stylized.Run()
	if not Config.Stylized.Enabled then return end

	StylizedWater.Start(Config.Stylized.Tag)
end

return Stylized
