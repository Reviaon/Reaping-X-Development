local Disaster = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Disaster")

local Types = require("./Types")

local Plan = {}

local names = Disaster.Config.Attributes

function Plan.Write(plan: Types.Plan)
	for key, name in names :: any do
		if key ~= "Kind" then
			workspace:SetAttribute(name, (plan :: any)[key])
		end
	end

	workspace:SetAttribute(names.Kind, plan.Kind)
end

function Plan.Cut(plan: Types.Plan, now: number)
	plan.Until = math.min(plan.Until, now)
	workspace:SetAttribute(names.Until, plan.Until)
end

function Plan.Clear()
	workspace:SetAttribute(names.Kind, nil)

	for _, name in names :: any do
		workspace:SetAttribute(name, nil)
	end
end

return Plan
