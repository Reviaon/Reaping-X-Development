--[[@
	**Creep**: whether a mob is still closing in on a target unseen, or the attack is on (`creep`)
	- **Shared by the pack:** one record per target, so the first one to break cover takes the rest with it
	- **`Quiet`** is asked as it takes a target (`Actions/AcquireTarget`): while true the target gets no mark or heartbeat, and the `Creep` state moves it
	- **It breaks** when one of them is provoked, within `strike`, looked at for `nerve` seconds (a different time every stare, so nobody can count on it), or `patience` is up
]]
local LookConfig = require("@game/ReplicatedStorage/Modules/Client/Controllers/Character/LookHandler/Config")
local MobTypes = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Character/MobTypes")

local Perception = require("../Senses/Perception")
local Sight = require("../Senses/Sight")

type Record = {
	Since: number,
	LastAt: number,
	Broken: boolean,
	Eyes: { [any]: number },
	Nerve: { [any]: number },
}

local Creep = {}

local random = Random.new()

local records: { [any]: { [Model]: Record } } = setmetatable({}, { __mode = "k" }) :: any

local function settingsOf(mob): MobTypes.Creep?
	return mob.Config.creep or nil
end

local function recordOf(mob, target: Model, forget: number, now: number): Record
	local key = mob.Team or mob
	local list = records[key]

	if not list then
		list = setmetatable({}, { __mode = "k" }) :: any
		records[key] = list
	end

	local record = list[target]

	if not record or now - record.LastAt > forget then
		record = { Since = now, LastAt = now, Broken = false, Eyes = setmetatable({}, { __mode = "k" }) :: any, Nerve = setmetatable({}, { __mode = "k" }) :: any }
		list[target] = record
	end

	record.LastAt = now

	return record
end

function Creep.View(target: Model): Vector3?
	local root = Perception.RootOf(target)
	if not root then return nil end

	local look = target:GetAttribute(LookConfig.Attribute)
	local yaw = if typeof(look) == "Vector2" then look.X else 0
	local facing = (root.CFrame * CFrame.Angles(0, math.rad(yaw), 0)).LookVector

	return Vector3.new(facing.X, 0, facing.Z)
end

function Creep.LookedAt(mob, target: Model): boolean
	local settings = settingsOf(mob)
	local root = Perception.RootOf(target)
	local view = Creep.View(target)
	if not settings or not root or not view or view.Magnitude < 1e-3 then return false end

	local offset = mob.Root.Position - root.Position
	local flat = Vector3.new(offset.X, 0, offset.Z)
	if flat.Magnitude > settings.seen or flat.Magnitude < 1e-3 then return false end
	if flat.Unit:Dot(view.Unit) < math.cos(math.rad(settings.view)) then return false end

	return Sight.Sees(mob, target)
end

function Creep.Quiet(mob, target: Model): boolean
	local settings = settingsOf(mob)
	if not settings then return false end

	local now = os.clock()
	local record = recordOf(mob, target, settings.forget, now)
	if record.Broken then return false end

	local distance = mob:DistanceTo((Perception.RootOf(target) :: BasePart).Position)

	if mob:Provoker() or distance <= settings.strike or now - record.Since >= settings.patience then
		record.Broken = true
		return false
	end

	if not Creep.LookedAt(mob, target) then
		record.Eyes[mob] = nil
		return true
	end

	if not record.Eyes[mob] then
		record.Eyes[mob] = now
		record.Nerve[mob] = random:NextNumber(settings.nerve[1], settings.nerve[2])
	end

	record.Broken = now - record.Eyes[mob] >= record.Nerve[mob]

	return not record.Broken
end

function Creep.Held(mob, target: Model): boolean
	local list = records[mob.Team or mob]
	local record = list and list[target]

	return record ~= nil and record.Eyes[mob] ~= nil
end

return Creep
