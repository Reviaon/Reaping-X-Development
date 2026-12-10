return function(mob)
	if mob.Blackboard.Scatter ~= true then return false end

	local gnaw = mob.Config.gnaw

	if not gnaw or not gnaw.scatter or not mob:TargetRoot() then
		mob.Blackboard.Scatter = nil
		return false
	end

	return true
end
