local Jloader = require("@game/ReplicatedStorage/JLoader")
local Perception = require("../../../Senses/Perception")
local Prowl = require("../../Prowl")

local random = Random.new()

local function roll(mob, howl)
	mob.Blackboard.HowlAt = os.clock() + random:NextNumber(howl.cooldown[1], howl.cooldown[2])
end

local function heard(mob, howl): boolean
	local now = os.clock()

	for other in Jloader.GetService("MobService"):GetMobs() do
		if other == mob or other.Dead or not other.Root or other.Name ~= mob.Name then continue end

		local at = other.Blackboard.HowledAt

		if at and now - at < howl.quiet and (other.Root.Position - mob.Root.Position).Magnitude <= howl.pack then
			return true
		end
	end

	return false
end

return function(mob)
	local howl = mob.Config.howl
	if not howl or not mob.Root then return false end

	local blackboard = mob.Blackboard
	if blackboard.Howling then return true end
	if Prowl.Silent(mob) then return false end

	if not blackboard.HowlAt then
		roll(mob, howl)
		return false
	end

	if os.clock() < blackboard.HowlAt then return false end
	if not Perception.NearestPlayer(mob.Root.Position, howl.range) then return false end

	if heard(mob, howl) then
		roll(mob, howl)
		return false
	end

	return true
end
