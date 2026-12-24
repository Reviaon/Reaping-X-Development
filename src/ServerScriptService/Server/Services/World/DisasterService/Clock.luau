--[[@
	**Clock**: when disasters strike during a match, and where
	- The first comes `First` seconds in, each other one `Gap` seconds after the last has settled, one at a time
	- It waits out rain (for a `Dry` one), a border that is closing and an arena with nobody alive
	- **Round the clock in order:** a match opens on any sector, then each strike is the next number round, whether or not anybody is there. One that can't strike yet is waited for, never skipped
]]
local Jloader = require("@game/ReplicatedStorage/JLoader")
local Border = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Border")
local EnvironmentTypes = require("@game/ReplicatedStorage/Libraries/EnvironmentLibrary/Types")

local Config = require("./Config")
local Types = require("./Types")

local Clock = {}

local random = Random.new()
local running = 0
local at: number? = nil
local due: number? = nil

local function pick(weights: { [any]: number }): any
	local total = 0

	for _, weight in weights do
		total += weight
	end

	local left = random:NextNumber() * total

	for key, weight in weights do
		left -= weight
		if left <= 0 then return key end
	end

	return nil
end

local function closing(): boolean
	local plan = Border.Plan()
	return plan ~= nil and plan.From ~= plan.To and Border.Progress(plan) < 1
end

local function sectorNow(service): Types.Sector?
	local sectors = service:Sectors()
	if #sectors == 0 then return nil end

	at = at or random:NextInteger(1, #sectors)

	return sectors[((at :: number) - 1) % #sectors + 1]
end

local function strike(service, arena: string, settings: EnvironmentTypes.Disasters): boolean
	if closing() or Jloader.GetService("TributeService"):Count(arena) == 0 then return false end

	local kind, sector = pick(settings.Pool), sectorNow(service)
	if not kind or not sector or not service:Strike(kind, sector.Name) then return false end

	at = (at :: number) + settings.Turn

	return true
end

local function rest(seconds: number)
	due = os.clock() + seconds
	task.wait(seconds)
end

function Clock.Left(): number?
	return if due then math.max(due - os.clock(), 0) else nil
end

function Clock.Where(service): string?
	local sector = if due then sectorNow(service) else nil
	return sector and sector.Name
end

function Clock.Start(service, arena: string, settings: EnvironmentTypes.Disasters)
	Clock.Stop()

	local mine = running

	task.spawn(function()
		rest(random:NextNumber(settings.First.Min, settings.First.Max))

		while running == mine do
			if service:Current() or strike(service, arena, settings) then
				while running == mine and service:Current() do
					task.wait(1)
				end

				if running == mine then
					rest(random:NextNumber(settings.Gap.Min, settings.Gap.Max))
				end
			else
				rest(Config.Retry)
			end
		end
	end)
end

function Clock.Stop()
	running += 1
	due = nil
	at = nil
end

return Clock
