return function(mob)
	return mob.Quiet == true and mob:GetTarget() ~= nil
end
