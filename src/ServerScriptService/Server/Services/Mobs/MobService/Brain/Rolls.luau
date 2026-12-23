--[[@
	**Rolls**: the one place a tree's checks roll a `chance`
	- **Only when free:** a mob locked in an attack or a dash rolls nothing, so a chance is never spent on a move it can't make
	- **An answer stands** for `retry` seconds, yes or no: a yes that has to wait for a clear lane is still a yes, and isn't rolled again until it fails
	- **No `chance`** always passes
]]
local Rolls = {}

export type Roll = { Until: number, Passed: boolean }

local RETRY = 1

local random = Random.new()

function Rolls.Pass(mob, key: string, chance: number?, retry: number?): (boolean, string?)
	if mob.Machine:IsLocked() then return false, "busy" end
	if not chance then return true end

	local now = os.clock()
	local rolls: { [string]: Roll } = mob.Blackboard.Rolls or {}
	local roll = rolls[key]

	mob.Blackboard.Rolls = rolls

	if not roll or now >= roll.Until then
		roll = { Until = now + (retry or RETRY), Passed = random:NextNumber() <= chance }
		rolls[key] = roll
	end

	return roll.Passed, if roll.Passed then nil else "lost its roll"
end

function Rolls.Describe(mob, now: number): { string }
	local lines = {}

	for key, roll in mob.Blackboard.Rolls or {} :: { [string]: Roll } do
		if now < roll.Until then
			table.insert(lines, string.format("%s %s, %.1fs left", key, if roll.Passed then "won" else "lost", roll.Until - now))
		end
	end

	table.sort(lines)

	return lines
end

return Rolls
