local Perception = require("../../Senses/Perception")

local Hidden = {}

local function hunting(mob, target: Model): boolean
	if mob.Target == target or mob.LastProvoker == target then return true end

	local ledger = mob.Ledger
	return ledger ~= nil and ledger.Entries[target] ~= nil
end

local function forget(mob, target: Model)
	local ledger = mob.Ledger

	if ledger then
		ledger.Entries[target] = nil

		if ledger.Focus == target then
			ledger.Focus = nil
			ledger.FocusSince = 0
		end
	end

	local memory = mob.Sightings

	if memory then
		memory[target] = nil
	end

	if mob.LastProvoker == target then
		mob.LastProvoker = nil
	end

	local search = mob.Blackboard.Search

	if search and search.Target == target then
		mob.Blackboard.Search = nil
	end

	if mob.Target == target then
		mob:SetTarget(nil)
	end
end

function Hidden.React(mobs, target: Model)
	local root = Perception.RootOf(target)
	if not root then return end

	local kept: { [any]: boolean } = {}
	local teams: { [any]: boolean } = {}

	for mob in mobs do
		if mob.Dead or not mob.Root or not hunting(mob, target) then continue end

		local sneak = mob.Config.sneak
		local close = not sneak or (mob.Root.Position - root.Position).Magnitude <= sneak.lose

		if mob.Team then
			teams[mob.Team] = true
		end

		if close then
			if mob.Team then
				kept[mob.Team] = true
			end
		else
			forget(mob, target)
		end
	end

	for team in teams do
		if not kept[team] then
			team:Drop(target)
			team:ForgetSighting(target)
		end
	end
end

return Hidden
