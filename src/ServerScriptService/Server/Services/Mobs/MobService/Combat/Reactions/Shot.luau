--[[@
	**Shot**: a mob hit by a projectile from far off doesn't know who fired it, so it heads the way the shot came from instead of aggroing the shooter (`soft_aggro`, Jae: players can bait other players into mobs)
	- **When:** the shooter is farther than `range` (its `detect_range` by default) and isn't already its target or on its threat ledger; nearer, or someone it already hunts, is aggroed as before
	- **What:** a search (`Blackboard.Search`, run by the `Search` state) toward where the shot was fired from, at most `reach` studs, at `speed`, looking around `radius` there until `time` runs out; it shows its `confuse` mark
	- **Bait:** it acquires targets as usual on the way, so whoever it notices first (the shooter or anyone near them) becomes its target
	- **Pack:** packmates within `pack` studs that have no target go along
	- **Busy:** a mob already on a target keeps it (its targeting clears the search)
]]
local Lead = require("../../Senses/Lead")
local Notice = require("../../Senses/Notice")
local Perception = require("../../Senses/Perception")

local Shot = {}

local CAUSE = "who shot it"

local function settingsOf(mob)
	local settings = mob.Config.soft_aggro
	return if typeof(settings) == "table" then settings else nil
end

local function hunts(mob, attacker: Model): boolean
	if mob.Target == attacker or mob.LastProvoker == attacker then return true end

	local ledger = mob.Ledger
	return ledger ~= nil and ledger.Entries[attacker] ~= nil
end

local function send(mob, origin: Vector3, settings): boolean
	if not Lead.Follow(mob, origin, settings, CAUSE) then return false end

	mob.ShotAt = os.clock()

	return true
end

function Shot.Soft(mob, attacker: Model): boolean
	local settings = settingsOf(mob)
	if not settings or mob.Dead or not mob.Root then return false end
	if hunts(mob, attacker) then return false end

	local root = Perception.RootOf(attacker)
	if not root then return false end

	local range = settings.range or mob:Setting("detect_range")
	return (root.Position - mob.Root.Position).Magnitude > range
end

function Shot.React(mobs, mob, attacker: Model, origin: Vector3): boolean
	if not Shot.Soft(mob, attacker) then return false end

	if mob.Target then
		mob.ShotAt = os.clock()
		return true
	end

	local settings = settingsOf(mob)
	if not send(mob, origin, settings) then return false end

	Notice.Puzzle(mob)

	if settings.pack <= 0 or not mob.Team then return true end

	for other in mobs do
		if other == mob or other.Team ~= mob.Team or other.Dead or not other.Root or other.Target then continue end
		if (other.Root.Position - mob.Root.Position).Magnitude > settings.pack then continue end

		local own = settingsOf(other)

		if own and send(other, origin, own) then
			Notice.Puzzle(other)
		end
	end

	return true
end

return Shot
