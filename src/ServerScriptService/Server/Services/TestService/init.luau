local Jloader = require("@game/ReplicatedStorage/JLoader")

local Config = require("@self/Config")
local Hold = require("@self/Hold")
local Types = require("@self/Types")

local TestService = Jloader.CreateService({ Name = script.Name })

TestService.Changed = Jloader.GlobalFunctions.Signal.new()

function TestService:Enabled(): boolean
	return workspace:GetAttribute(Config.Attribute) == true
end

function TestService:SetEnabled(enabled: boolean)
	workspace:SetAttribute(Config.Attribute, enabled)

	if not enabled then
		Hold.Stop()
	end

	self.Changed:Fire(enabled)
end

function TestService:Init()
	workspace:SetAttribute(Config.Attribute, Config.Enabled)

	local MapService = Jloader.GetService("MapService")

	MapService.Anchored:Connect(function(_name: string, stands: { Types.Stand })
		if self:Enabled() then
			Hold.Start(MapService:Lineup(stands))
		end
	end)

	MapService.Reused:Connect(function(_name: string, stands: { Types.Stand })
		if self:Enabled() then
			Hold.Start(MapService:Lineup(stands))
			Hold.Open()
		end
	end)

	MapService.Built:Connect(Hold.Open)
end

return TestService
