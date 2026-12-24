--[[@
	**Interest**: how long a mob keeps at a player it has no way to reach (`patience`)
	- **Three stretches:** `seek` tries the ways up, `linger` hangs about below, then it `leave`s. The `Stalk` state acts them out
	- **Shared by the pack:** one clock per player; packmates turn away one after another (`stagger`)
	- **Being hurt** from up there wears it down faster (`hurt`)
	- **Leaving** (`Lost`): that player isn't noticed, heard or fought for `ignore` seconds, unless they move `moved` studs from where they were. Coming back, it has less patience
	- **Out of sight** up there (`Placed`, `Holds`) they are still known to be there, until they move `moved` studs from where they were last noticed
	- **Reachable again,** patience slowly returns
]]
local MobTypes = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Character/MobTypes")

local Perception = require("../Senses/Perception")

export type Phase = "seek" | "linger" | "leave"

type Left = { Until: number, Where: Vector3 }

type Record = {
	Spent: number,
	At: number,
	Where: Vector3?,
	Seek: number,
	Linger: number,
	Left: { [any]: Left },
}

local Interest = {}

local GAP = 3
local RECOVER = 0.4
local AGAIN = 0.5
local PLACES = 4

local random = Random.new()
local records: { [any]: { [Model]: Record } } = setmetatable({}, { __mode = "k" }) :: any

local function settingsOf(mob): MobTypes.Patience?
	return mob.Config.patience or nil
end

local function peek(mob, target: Model?): Record?
	local list = records[mob.Team or mob]
	return if list and target then list[target] else nil
end

local function recordOf(mob, target: Model, settings: MobTypes.Patience): Record
	local key = mob.Team or mob
	local list = records[key]

	if not list then
		list = setmetatable({}, { __mode = "k" }) :: any
		records[key] = list
	end

	local record = list[target]

	if not record then
		record = {
			Spent = 0,
			At = os.clock(),
			Seek = random:NextNumber(settings.seek[1], settings.seek[2]),
			Linger = random:NextNumber(settings.linger[1], settings.linger[2]),
			Left = setmetatable({}, { __mode = "k" }) :: any,
		}
		list[target] = record
	end

	return record
end

function Interest.Tick(mob, target: Model)
	local settings = settingsOf(mob)
	if not settings then return end

	local record = recordOf(mob, target, settings)
	local now = os.clock()
	local gap = now - record.At

	record.Spent = if gap > GAP then math.max(record.Spent - gap * RECOVER, 0) else record.Spent + gap
	record.At = now
end

function Interest.Placed(mob, target: Model)
	local record = peek(mob, target)
	local root = record and Perception.RootOf(target)

	if record and root then
		record.Where = root.Position
	end
end

function Interest.Holds(mob, target: Model): boolean
	local settings = settingsOf(mob)
	local record = peek(mob, target)
	local root = Perception.RootOf(target)
	if not settings or not record or not record.Where or not root or os.clock() - record.At > GAP then return false end

	return (root.Position - record.Where).Magnitude <= settings.moved
end

function Interest.Phase(mob, target: Model?): Phase
	local settings = settingsOf(mob)
	local record = peek(mob, target)
	if not settings or not record then return "seek" end

	if record.Spent < record.Seek then return "seek" end

	local own = settings.stagger * (mob.Serial % PLACES) / (PLACES - 1)

	return if record.Spent < record.Seek + record.Linger + own then "linger" else "leave"
end

function Interest.Lost(mob, target: Model?): boolean
	local record = peek(mob, target)
	local left = record and record.Left[mob]
	if not record or not left then return false end

	local settings = settingsOf(mob)
	local root = Perception.RootOf(target)

	if settings and root and os.clock() < left.Until then
		if (root.Position - left.Where).Magnitude <= settings.moved then return true end

		record.Spent = math.min(record.Spent, (record.Seek + record.Linger) * AGAIN)
	end

	record.Left[mob] = nil

	return false
end

function Interest.Leave(mob): boolean
	local settings = settingsOf(mob)
	local target = mob.Target
	local record = peek(mob, target)
	local root = Perception.RootOf(target)
	if not settings or not record or not root or os.clock() - record.At > GAP then return false end
	if Interest.Phase(mob, target) ~= "leave" then return false end

	record.Left[mob] = { Until = os.clock() + settings.ignore, Where = root.Position }
	mob.Blackboard.Left = { At = os.clock(), From = root.Position }

	return true
end

function Interest.Hurt(mob, attacker: Model)
	local settings = settingsOf(mob)
	local record = peek(mob, attacker)
	if not settings or not record then return end

	if record.Left[mob] then
		if mob.Blackboard.Left then
			mob.Blackboard.Left.HurtAt = os.clock()
		end
	elseif os.clock() - record.At <= GAP then
		record.Spent += settings.hurt
	end
end

function Interest.Leaving(mob, seconds: number): boolean
	local left = mob.Blackboard.Left
	return left ~= nil and os.clock() - left.At < seconds
end

function Interest.Hounded(mob, seconds: number): boolean
	local left = mob.Blackboard.Left
	return left ~= nil and left.HurtAt ~= nil and os.clock() - left.HurtAt < seconds
end

function Interest.Describe(mob): string?
	local target = mob.Target
	local record = peek(mob, target)
	if not record or os.clock() - record.At > GAP then return nil end

	return string.format("can't reach %s: %s, %.0fs in, gives up after %.0fs", (target :: Model).Name, Interest.Phase(mob, target), record.Spent, record.Seek + record.Linger)
end

return Interest
