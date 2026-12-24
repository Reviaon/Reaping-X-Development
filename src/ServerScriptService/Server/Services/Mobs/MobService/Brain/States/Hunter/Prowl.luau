--[[@
	**Prowl**: one wolf's part in the pack's hunt (`Brain/Prowl`)
	- **The leader** walks to the plan's goal, lopes while a scent is still far off, and waits for anyone far behind
	- **The rest** walk the ground it walked, each at its place in the `file`; they match its pace, lope to catch up, and wait when they are ahead of their place
	- **When one has a target,** the others leave the file and go to it
	- **At a stop** they stand and look round with their heads; the leader noses about (`idle_actions`)
]]
local MobTypes = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Character/MobTypes")

local Gaze = require("../../../Body/Gaze")
local Path = require("../../../Path")
local Prowl = require("../../Prowl")

local REFRESH = 0.25
local CATCH = { From = 14, To = 4 }
local WAIT = { From = -3, To = 3 }
local CLOSE = 0.06
local KEEP = { 0.6, 1.15 }

local random = Random.new()

local function hush(mob, data)
	if data.Action then
		mob.Animation:Stop(data.Action)
		data.Action = nil
	end
end

local function stand(mob, data, sniff: boolean)
	mob:Stop()
	data.MovedAt = nil
	Gaze.Glance(mob, data, os.clock())

	local actions = mob.Config.idle_actions

	if sniff and not data.Sniffed and actions and #actions > 0 then
		data.Sniffed = true
		data.Action = actions[random:NextInteger(1, #actions)]
		mob.Animation:PlayAction(data.Action)
	end
end

local function go(mob, data, goal: Vector3, speed: string | number)
	local now = os.clock()
	if data.MovedAt and now - data.MovedAt < REFRESH then return end

	hush(mob, data)
	data.Sniffed = false
	data.MovedAt = now
	mob:MoveTo(Path.Steer(mob, goal) or Path.Round(mob, goal), speed)
end

local function lead(mob, data, plan, settings: MobTypes.Prowl)
	local furthest = Prowl.Furthest(mob)

	if not plan.Goal or furthest > settings.stray * 2 then
		stand(mob, data, plan.Stage == "Stop")
		return
	end

	go(mob, data, plan.Goal, if furthest > settings.stray then "walk_speed" elseif Prowl.Hurries(mob, plan) then settings.lope else settings.speed)
end

local function follow(mob, data, plan, leader, settings: MobTypes.Prowl)
	local slot = settings.file[(Prowl.Place(mob, leader) - 1) % #settings.file + 1]
	local spot, gap = Prowl.File(mob, plan, leader, slot)
	local going = leader.Moving and not leader.Stopping
	local waiting = if data.Waiting then gap < WAIT.To else gap < WAIT.From

	if not going then
		waiting = if data.Waiting then gap < CATCH.From else gap < CATCH.To
	end

	data.Waiting = waiting

	if waiting then
		data.Chasing = false
		stand(mob, data, false)
		return
	end

	local walk, lope = mob:Setting(settings.speed), mob:Setting(settings.lope)

	data.Chasing = if data.Chasing then gap > CATCH.To else gap > CATCH.From

	local pace = if data.Chasing or going and leader.DesiredSpeed > walk + 1 then lope else walk

	go(mob, data, spot, pace * math.clamp(1 + gap * CLOSE, KEEP[1], KEEP[2]))
end

return {
	Travels = true,

	Enter = function(mob, data)
		data.MovedAt = nil
		data.Sniffed = false
		Path.Drop(mob)
	end,

	Update = function(mob, data)
		local comrade = Prowl.Comrade(mob)

		if comrade then
			go(mob, data, comrade.Root.Position, if comrade.Quiet then mob.Config.prowl.speed else mob.Config.prowl.lope)
			return
		end

		local plan = Prowl.Step(mob)
		local leader = plan and plan.Lead
		if not plan or not leader or not leader.Root then return end

		if leader == mob then
			lead(mob, data, plan, mob.Config.prowl)
		else
			follow(mob, data, plan, leader, mob.Config.prowl)
		end
	end,

	Exit = function(mob, data)
		hush(mob, data)
		mob:Stop()
		Path.Drop(mob)
	end,
}
