local StylizedWater = require("@game/ReplicatedStorage/Utilities/StylizedWater")
local Config = require("./Config")

local Stylized = {}

local hides: { [any]: boolean? } = {}

function Stylized.Run()
	if not Config.Stylized.Enabled then return end

	StylizedWater.Start(Config.Stylized.Tag)
end

function Stylized.Hide(key: any, hidden: boolean)
	if (hides[key] == true) == hidden then return end

	hides[key] = if hidden then true else nil
	StylizedWater.SetShown(next(hides) == nil)
end

return Stylized
