local Hearing = require("../../Senses/Hearing")

return function(mob)
	Hearing.Listen(mob)

	return false
end
