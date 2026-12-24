--[[@
	**DisasterNear**: whether a disaster is about to reach a mob, or is on it
	- One that got out of its way keeps clear until it has passed over the mob's home as well, so it doesn't walk back into it
]]
local Disaster = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Disaster")

return function(mob)
	local plan, definition = Disaster.Current()
	if not plan or not definition then return false end

	local due = Disaster.Due(mob.Root.Position)
	if due then return due > -definition.Last and due < definition.Flee.Before end
	if mob.Blackboard.Evacuated ~= plan.Warn then return false end

	local home = if mob.Home then Disaster.Due(mob.Home) else nil

	return home ~= nil and home > -definition.Last
end
