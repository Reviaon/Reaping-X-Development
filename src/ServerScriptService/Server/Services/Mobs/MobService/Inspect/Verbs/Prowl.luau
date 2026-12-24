local Prowl = require("../../Brain/Prowl")

local Verb = { Selects = true }

function Verb.Run(mobs): string
	local sent = 0

	for _, mob in mobs do
		if Prowl.Rouse(mob) then
			sent += 1
		end
	end

	return if sent > 0 then "the pack sets off hunting" else "this kind doesn't prowl"
end

return Verb
