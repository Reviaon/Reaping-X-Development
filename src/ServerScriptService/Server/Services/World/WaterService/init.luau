--[[@
	**WaterService**: surveys the lakes of a map once it is built, so clients can draw them clear.
	- **Why the server:** clients stream only part of the map; the server has all of it.
	- **Which:** every part under the map tagged `StylizedWater`. The survey is a string attribute on the part, so late joiners get it too.
	- **What for:** `StylizedWater` reads it for see-through water, depth colour, foam on the banks and light on the bed (`Presets/<Preset>`.Layers).
]]
local CollectionService = game:GetService("CollectionService")

local Jloader = require("@game/ReplicatedStorage/JLoader")
local Survey = require("@game/ReplicatedStorage/Utilities/StylizedWater/Shore/Survey")

local Config = require("@self/Config")

local WaterService = Jloader.CreateService({ Name = script.Name })

local started = false

local function rootOf(map: string): Instance?
	local found: Instance? = workspace

	for _, segment in Config.Map do
		found = found and found:FindFirstChild(segment)
	end

	return found and found:FindFirstChild(map)
end

function WaterService:Survey(part: BasePart, root: Instance)
	local began = os.clock()
	local text = Survey.Run(part, root, Config.Survey)

	if not part:IsDescendantOf(workspace) then return end

	part:SetAttribute(Config.Attribute, text)
	print(("[WaterService]: Surveyed %s in %.1fs (%d bytes)"):format(part:GetFullName(), os.clock() - began, #text))
end

function WaterService:Load()
	if started then return end
	started = true

	Jloader.GetService("MapService").Built:Connect(function(map: string)
		local root = rootOf(map)
		if not root then return end

		for _, part in CollectionService:GetTagged(Config.Tag) do
			if part:IsA("BasePart") and part:IsDescendantOf(root) and not part:GetAttribute(Config.Attribute) then
				task.spawn(self.Survey, self, part, root)
			end
		end
	end)
end

return WaterService
