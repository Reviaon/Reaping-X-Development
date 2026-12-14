local Vault = require("../../Body/Movement/Vault")

local Section = {}

function Section.Brief(mob): string?
	return if mob.Vaulting then "vaulting" else nil
end

function Section.Report(mob): { string }
	return Vault.Describe(mob)
end

return Section
