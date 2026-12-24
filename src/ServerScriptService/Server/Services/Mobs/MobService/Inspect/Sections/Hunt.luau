local Prowl = require("../../Brain/Prowl")

local Section = {}

function Section.Brief(mob): string?
	if mob.Quiet and mob.Target then return "unseen" end

	return Prowl.Brief(mob)
end

function Section.Report(mob): { string }
	return Prowl.Describe(mob)
end

return Section
