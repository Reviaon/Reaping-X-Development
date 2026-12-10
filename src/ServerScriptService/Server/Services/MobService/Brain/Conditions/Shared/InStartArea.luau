local Bounds = require("../../../World/Bounds")

return function(mob)
	return Bounds.OffLimits(mob.Root.Position)
end
