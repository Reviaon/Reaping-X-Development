local Jloader = require("@game/ReplicatedStorage/JLoader")
local EnvironmentLibrary = require("@game/ReplicatedStorage/Libraries/EnvironmentLibrary")
local EnvironmentTypes = require("@game/ReplicatedStorage/Libraries/EnvironmentLibrary/Types")

local Weather = {}

Weather.Changed = Jloader.GlobalFunctions.Signal.new()

local Attributes = EnvironmentLibrary.Attributes
local DayClock = Jloader.GlobalFunctions.DayClock

local current: string? = nil
local last: string? = nil
local finish = 0
local plan: EnvironmentTypes.Schedule? = nil
local nextRoll = 0

local function publish(name: string?, start: number?, finish: number?)
	current = name
	workspace:SetAttribute(Attributes.Weather, name)
	workspace:SetAttribute(Attributes.WeatherStart, start)
	workspace:SetAttribute(Attributes.WeatherEnd, finish)
	Weather.Changed:Fire(name)
end

function Weather.Current(): string?
	return current
end

function Weather.Entry(): EnvironmentTypes.Weather?
	return EnvironmentLibrary.Weather(current)
end

function Weather.Set(name: string, duration: number?): boolean
	local entry = EnvironmentLibrary.Weather(name)

	if not entry then
		warn(`[EnvironmentService] No weather "{name}" in EnvironmentLibrary.Weathers`)
		return false
	end

	local length = duration or entry.Duration[2] or entry.Duration[1]
	local start = workspace:GetServerTimeNow()

	last = name
	finish = start + length
	publish(name, start, finish)

	return true
end

function Weather.Clear()
	if current then
		publish(nil, nil, nil)
	end
end

local function allowed(entry: EnvironmentTypes.Weather): boolean
	if not entry.Times then return true end

	local time = DayClock.TimeAt(DayClock.Now())

	return time ~= nil and table.find(entry.Times, time) ~= nil
end

local function roll(plan: EnvironmentTypes.Schedule): string?
	if math.random() >= plan.Chance then return nil end

	local names: { string } = {}
	local total = 0

	for name, weight in plan.Pool do
		local entry = EnvironmentLibrary.Weather(name)

		if entry and weight > 0 and allowed(entry) then
			table.insert(names, name)
		end
	end

	table.sort(names)

	if #names > 1 and last and table.find(names, last) then
		table.remove(names, table.find(names, last))
	end

	for _, name in names do
		total += plan.Pool[name]
	end

	local pick = math.random() * total

	for _, name in names do
		pick -= plan.Pool[name]
		if pick <= 0 then return name end
	end

	return nil
end

function Weather.Start(arena: EnvironmentTypes.Arena)
	last = nil
	plan = arena.Weather
	Weather.Clear()

	if plan then
		nextRoll = workspace:GetServerTimeNow() + plan.Interval

		if plan.Start then
			Weather.Set(plan.Start)
		end
	end
end

function Weather.Run(poll: number)
	while true do
		local now = workspace:GetServerTimeNow()

		if current and now >= finish then
			Weather.Clear()
		end

		if plan and now >= nextRoll then
			nextRoll = now + plan.Interval

			local name = if current then nil else roll(plan)
			local entry = name and EnvironmentLibrary.Weather(name)

			if name and entry then
				local low, high = entry.Duration[1], entry.Duration[2] or entry.Duration[1]
				Weather.Set(name, low + math.random() * (high - low))
			end
		end

		task.wait(poll)
	end
end

function Weather.Validate()
	for _, arenaName in EnvironmentLibrary.Arenas() do
		local plan = EnvironmentLibrary.Arena(arenaName).Weather

		for name in if plan then plan.Pool else {} do
			if not EnvironmentLibrary.Weather(name) then
				warn(`[EnvironmentService] Arena "{arenaName}" rolls weather "{name}", which has no module in Weathers`)
			end
		end
	end
end

return Weather
