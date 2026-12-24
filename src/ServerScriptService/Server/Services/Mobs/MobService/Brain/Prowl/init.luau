--[[@
	**Prowl**: a pack's hunt while it has nobody to fight (`prowl`); the `Prowl` state moves each of them by it
	- **One plan per pack**, moved on by its leader; a leader that dies, gets a target or is held is replaced by the next to ask
	- **Stages:** `Rest` at home, `Howl` to open the hunt, `Roam` to the next stop, `Stop` to listen and nose the air, `Track` along a scent
	- **A trail** is followed mark by mark to whoever left it. It ends when it runs out, after `scent.follow` seconds, or at the edge of where they may go
	- **One that finds somebody** (`Comrade`) draws the rest to it, quietly while it is still unseen
	- **Home** (`mob.Home`) moves to each stop, so the leash, healing and wandering follow the pack; `range` is counted from where it first appeared
	- **The file** walks the ground its leader walked (`Trail`), so it bends round corners and nobody turns back for a place that swung away
	- **Stirred** (`Stir`): a noise or lost prey sets a resting pack off again without a howl
]]
local MobTypes = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Character/MobTypes")

local Interest = require("../Combat/Interest")
local Route = require("@self/Route")
local Scent = require("../World/Scent")
local Trail = require("@self/Trail")
local Types = require("@self/Types")

type Plan = Types.Plan

local Prowl = {}

local ARRIVE = 10
local NOSE = 0.5
local AHEAD = 14
local BETWEEN = 1.3
local OVERTIME = 1.6
local SLACK = 8
local RETRY = 1.5
local SPACING = 4
local LOST = 3
local HOMEWARD = 12
local PARTED = 12
local HOUNDED = 6
local STUCK = { Step = 5, Time = 4, Skips = 2, Marks = 3, Forget = 8 }

local random = Random.new()
local plans: { [any]: Plan } = setmetatable({}, { __mode = "k" }) :: any

local function settingsOf(mob): MobTypes.Prowl?
	return mob.Config.prowl or nil
end

local function roll(range: { number }): number
	return random:NextNumber(range[1], range[2])
end

local function members(mob): { [any]: boolean }
	return if mob.Team then mob.Team.Members else { [mob] = true }
end

local function planOf(mob, settings: MobTypes.Prowl): Plan
	local key = mob.Team or mob
	local plan = plans[key]

	if not plan then
		plan = {
			Den = mob.Home,
			Stage = "Rest" :: Types.Stage,
			Until = os.clock() + roll(settings.first),
			EndsAt = 0,
			Heading = random:NextNumber(0, math.pi * 2),
			Forgotten = setmetatable({}, { __mode = "k" }) :: any,
			NoseAt = 0,
			SpotAt = 0,
			Crumbs = {},
			Step = 1,
			Seeking = false,
			Keen = false,
			Lost = 0,
		} :: Plan
		plans[key] = plan
	end

	return plan
end

local function free(mob): boolean
	return not mob.Dead and mob.Root ~= nil and not mob.Target and not mob:IsDisabled() and not mob.Blackboard.Returning
end

function Prowl.Comrade(mob): any?
	local closest, distance = nil, math.huge

	for member in members(mob) do
		if member == mob or member.Dead or not member.Target or not member.Root or Interest.Lost(mob, member.Target) then continue end

		local away = mob:DistanceTo(member.Root.Position)

		if away < distance then
			closest, distance = member, away
		end
	end

	return closest
end

local function settle(mob, plan: Plan, settings: MobTypes.Prowl)
	local here = mob.Root.Position
	local offset = here - plan.Den
	if Vector3.new(offset.X, 0, offset.Z).Magnitude > settings.range or not Route.Allowed(here) then return end

	for member in members(mob) do
		member.Home = here
	end
end

local function rest(plan: Plan, settings: MobTypes.Prowl, now: number)
	plan.Stage = "Rest"
	plan.Until = now + roll(settings.rest)
	plan.Goal = nil
	plan.Track = nil
	plan.Lead = nil
end

local function headHome(mob, plan: Plan, now: number)
	plan.Stage = "Roam"
	plan.Way = nil
	plan.Goal = mob.Home
	plan.Until = now + HOMEWARD
	plan.Lost = 0
end

local function roam(mob, plan: Plan, settings: MobTypes.Prowl, now: number, toward: Vector3?)
	plan.Stage = "Stop"
	plan.Goal = nil
	plan.Until = now + RETRY
	if plan.Seeking then return end

	plan.Seeking = true

	task.spawn(function()
		local way = Route.Leg(mob, plan, settings, toward)
		local found = os.clock()

		plan.Seeking = false
		if plan.Stage ~= "Stop" or plan.Lead ~= mob or not free(mob) then return end

		if not way then
			plan.Lost += 1
			plan.Heading += math.pi

			if plan.Lost >= LOST and mob:HomeDistance() > ARRIVE * 2 then
				headHome(mob, plan, found)
			end

			return
		end

		plan.Lost = 0
		plan.Stage = "Roam"
		plan.Way = way
		plan.Keen = toward ~= nil
		plan.Step = 1
		plan.Goal = way[1]
		plan.Until = found + #way * SPACING / mob:Setting(settings.speed) * OVERTIME + SLACK
	end)
end

local function reach(mob, least: number): number
	local interval = if mob.Tier then mob.Tier.interval else 0

	return math.max(least, mob.DesiredSpeed * interval * BETWEEN)
end

local function arrived(mob, plan: Plan): boolean
	local way = plan.Way
	local near = reach(mob, ARRIVE)
	if not way then return mob:DistanceTo(plan.Goal :: Vector3) <= ARRIVE end

	while plan.Step < #way and mob:DistanceTo(way[plan.Step]) <= math.max(near, AHEAD) do
		plan.Step += 1
	end

	if plan.Step >= #way and mob:DistanceTo(way[plan.Step]) <= near then return true end

	plan.Goal = way[plan.Step]

	return false
end

local function stop(mob, plan: Plan, settings: MobTypes.Prowl, now: number)
	settle(mob, plan, settings)
	plan.Goal = nil
	plan.Way = nil
	plan.Track = nil

	if now >= plan.EndsAt then
		rest(plan, settings, now)
		return
	end

	plan.Stage = "Stop"
	plan.Until = now + roll(settings.pause)
end

local function stuck(mob, plan: Plan, now: number): boolean
	local here = mob.Root.Position

	if not plan.Goal or not plan.Spot or (plan.Spot - here).Magnitude > STUCK.Step then
		plan.Spot = here
		plan.SpotAt = now
		return false
	end

	return now - plan.SpotAt > STUCK.Time
end

local function past(plan: Plan): boolean
	local trail = plan.Track
	if not trail or trail.Skips >= STUCK.Skips then return false end

	local ahead: Scent.Mark? = nil

	for _ = 1, STUCK.Marks do
		local following = Scent.Next(trail.Owner, ahead or trail.Mark)
		if not following or not Route.Allowed(following.Position) then break end

		ahead = following
	end

	if not ahead then return false end

	trail.Mark = ahead
	trail.Skips += 1
	plan.Goal = ahead.Position
	plan.Spot = nil

	return true
end

local function giveUp(mob, plan: Plan, settings: MobTypes.Prowl, now: number)
	if past(plan) then return end

	if plan.Track then
		plan.Forgotten[plan.Track.Owner] = now + STUCK.Forget
	end

	stop(mob, plan, settings, now)
	plan.Heading += math.pi
	plan.Spot = nil
end

local function skip(plan: Plan, now: number): (Model) -> boolean
	return function(character: Model): boolean
		return (plan.Forgotten[character] or 0) > now
	end
end

local function nose(mob, plan: Plan, settings: MobTypes.Prowl, now: number)
	if plan.Track or now < plan.NoseAt then return end
	plan.NoseAt = now + NOSE

	for member in members(mob) do
		if not free(member) then continue end

		local owner, mark = Scent.Near(member.Root.Position, settings.scent.reach, skip(plan, now))

		if owner and mark and Route.Allowed(mark.Position) then
			plan.Stage = "Track"
			plan.Track = { Owner = owner, Mark = mark, Since = now, Skips = 0 }
			plan.Goal = mark.Position
			plan.EndsAt = math.max(plan.EndsAt, now + settings.scent.follow)
			return
		end
	end
end

local function track(mob, plan: Plan, settings: MobTypes.Prowl, now: number)
	local trail = plan.Track :: Types.Track

	local near = reach(mob, AHEAD)

	while mob:DistanceTo(trail.Mark.Position) <= near do
		local following = Scent.Next(trail.Owner, trail.Mark)

		if not following or not Route.Allowed(following.Position) then
			plan.Forgotten[trail.Owner] = now + settings.scent.forget
			stop(mob, plan, settings, now)
			return
		end

		plan.Heading = math.atan2(following.Position.Z - trail.Mark.Position.Z, following.Position.X - trail.Mark.Position.X)
		trail.Mark = following
		trail.Skips = 0
	end

	if now - trail.Since > settings.scent.follow then
		plan.Forgotten[trail.Owner] = now + settings.scent.forget
		stop(mob, plan, settings, now)
		return
	end

	plan.Goal = trail.Mark.Position
end

function Prowl.On(mob): boolean
	local settings = settingsOf(mob)
	if not settings or not mob.Root then return false end

	local plan = planOf(mob, settings)
	local now = os.clock()
	if plan.Stage ~= "Rest" or Prowl.Comrade(mob) then return true end
	if now < plan.Until or not free(mob) then return false end

	plan.Lead = mob
	plan.Crumbs = {}
	plan.EndsAt = now + settings.time
	plan.Until = now + settings.howl
	plan.Stage = "Howl"
	mob.Blackboard.HowlAt = now

	return true
end

function Prowl.Step(mob): Plan?
	local settings = settingsOf(mob)
	if not settings then return nil end

	local plan = planOf(mob, settings)
	local now = os.clock()
	local lead = plan.Lead

	if not lead or lead.Destroyed or not free(lead) then
		plan.Lead = mob
		plan.Crumbs = {}
		lead = mob
	end

	if lead ~= mob then return plan end

	Trail.Mark(plan.Crumbs, mob.Root.Position)

	if plan.Stage ~= "Howl" then
		nose(mob, plan, settings, now)
	end

	if stuck(mob, plan, now) then
		giveUp(mob, plan, settings, now)
	elseif plan.Stage == "Track" then
		track(mob, plan, settings, now)
	elseif plan.Stage == "Roam" then
		if arrived(mob, plan) or now >= plan.Until then
			stop(mob, plan, settings, now)
		end
	elseif plan.Stage ~= "Rest" and now >= plan.Until then
		local scent = settings.scent

		roam(mob, plan, settings, now, Scent.Air(mob.Root.Position, scent.air, scent.fresh, skip(plan, now)))
	end

	return plan
end

function Prowl.Stir(mob)
	local settings = settingsOf(mob)
	if not settings then return end

	local plan = planOf(mob, settings)
	if plan.Stage ~= "Rest" then return end

	local now = os.clock()

	plan.Stage = "Stop"
	plan.Until = now
	plan.EndsAt = now + settings.time
end

function Prowl.Depart(mob, from: Model)
	local settings = settingsOf(mob)
	local root = from.PrimaryPart
	if not settings or not root then return end

	local plan = planOf(mob, settings)
	local now = os.clock()

	plan.Forgotten[from] = now + mob.Config.patience.ignore
	if plan.PartedAt and now - plan.PartedAt < PARTED then return end

	local offset = mob.Root.Position - root.Position

	plan.PartedAt = now
	plan.Stage = "Stop"
	plan.Until = now
	plan.EndsAt = now + settings.time
	plan.Goal = nil
	plan.Way = nil
	plan.Track = nil
	plan.Lead = mob
	plan.Crumbs = {}
	plan.Heading = math.atan2(offset.Z, offset.X)
end

function Prowl.Rouse(mob): boolean
	local settings = settingsOf(mob)
	if not settings then return false end

	local plan = planOf(mob, settings)

	if plan.Stage == "Rest" then
		plan.Until = 0
	end

	return true
end

function Prowl.Silent(mob): boolean
	local plan = plans[mob.Team or mob]

	return plan ~= nil and plan.Stage ~= "Rest" and plan.Stage ~= "Howl"
end

function Prowl.Hurries(mob, plan: Plan): boolean
	local settings = settingsOf(mob)
	if not settings then return false end
	if Interest.Hounded(mob, HOUNDED) then return true end
	if plan.Track then return os.clock() - plan.Track.Mark.At > settings.scent.fresh end

	return plan.Keen and plan.Way ~= nil and mob:DistanceTo(plan.Way[#plan.Way]) > settings.scent.near
end

function Prowl.Furthest(mob): number
	local most = 0

	for member in members(mob) do
		if member ~= mob and free(member) then
			most = math.max(most, member:DistanceTo(mob.Root.Position))
		end
	end

	return most
end

function Prowl.File(mob, plan: Plan, leader, slot: Vector3): (Vector3, number)
	return Trail.Follow(plan.Crumbs, leader.Root.Position, mob.Root.Position, slot.X, slot.Z)
end

function Prowl.Place(mob, lead): number
	local place = 1

	for member in members(mob) do
		if member ~= mob and member ~= lead and not member.Dead and member.Serial < mob.Serial then
			place += 1
		end
	end

	return place
end

function Prowl.Describe(mob): { string }
	local settings = settingsOf(mob)
	if not settings then return { "doesn't prowl" } end

	local plan = planOf(mob, settings)
	local now = os.clock()
	local lines = { string.format("%s%s, %.0f studs from its first home", string.lower(plan.Stage), if plan.Lead == mob then " (leading)" else "", mob:DistanceTo(plan.Den)) }

	if plan.Stage == "Rest" then
		table.insert(lines, string.format("sets off in %.0fs", math.max(plan.Until - now, 0)))
	else
		table.insert(lines, string.format("rests in %.0fs", math.max(plan.EndsAt - now, 0)))
	end

	if plan.Track then
		table.insert(lines, string.format("on %s's trail for %.0fs, mark %.0fs old", plan.Track.Owner.Name, now - plan.Track.Since, now - plan.Track.Mark.At))
	elseif plan.Goal then
		table.insert(lines, string.format("%.0f studs to go", mob:DistanceTo(if plan.Way then plan.Way[#plan.Way] else plan.Goal)))
	end

	return lines
end

function Prowl.Brief(mob): string?
	local plan = plans[mob.Team or mob]
	if not plan or mob.Target or plan.Stage == "Rest" then return nil end

	return string.lower(plan.Stage)
end

return Prowl
