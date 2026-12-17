local Border = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Border")

local Plan = {}

function Plan.Write(centre: Vector3, centreTo: Vector3, from: number, to: number, start: number, finish: number)
	local names = Border.Config.Attributes

	workspace:SetAttribute(names.Centre, centre)
	workspace:SetAttribute(names.CentreTo, centreTo)
	workspace:SetAttribute(names.From, from)
	workspace:SetAttribute(names.To, to)
	workspace:SetAttribute(names.Start, start)
	workspace:SetAttribute(names.Finish, finish)
	workspace:SetAttribute(names.Active, true)
end

function Plan.Clear()
	for _, name in Border.Config.Attributes do
		workspace:SetAttribute(name, nil)
	end
end

return Plan
