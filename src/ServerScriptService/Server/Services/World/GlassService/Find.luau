local Glass = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Glass")

local Find = {}

function Find.Tag(root: Instance): number
	local count = 0

	for _, part in root:GetDescendants() do
		if Glass.Is(part) then
			part:AddTag(Glass.Config.Tag)
			count += 1
		end
	end

	return count
end

return Find
