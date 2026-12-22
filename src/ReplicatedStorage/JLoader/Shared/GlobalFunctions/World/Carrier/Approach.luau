local RetrievalLibrary = require("@game/ReplicatedStorage/Libraries/CharacterLibrary/RetrievalLibrary")

local Config = require("./Config")

local Approach = {}

type Plan = RetrievalLibrary.Plan

type Pace = { Speed: number, Cruise: number, Total: number }

type Track = { Points: { Vector3 }, Reached: { number }, Length: number, Pace: Pace }

local STEPS = 16

local tracks: { [Plan]: Track } = setmetatable({}, { __mode = "k" }) :: any

local function at(points: { Vector3 }, index: number): Vector3
	local count = #points

	if index < 1 then return points[1] * 2 - points[2] end
	if index > count then return points[count] * 2 - points[count - 1] end

	return points[index]
end

local function spline(points: { Vector3 }, along: number): Vector3
	local last = #points - 1
	local clamped = math.clamp(along, 0, last)
	local index = math.min(math.floor(clamped), last - 1)
	local t = clamped - index
	local t2, t3 = t * t, t * t * t
	local first = index + 1

	return at(points, first - 1) * ((1 - 3 * t + 3 * t2 - t3) / 6)
		+ at(points, first) * ((4 - 6 * t2 + 3 * t3) / 6)
		+ at(points, first + 1) * ((1 + 3 * t + 3 * t2 - 3 * t3) / 6)
		+ at(points, first + 2) * (t3 / 6)
end

local function measure(points: { Vector3 }): ({ number }, number)
	local reached = { 0 }
	local total = 0
	local last = points[1]

	for step = 1, (#points - 1) * STEPS do
		local here = spline(points, step / STEPS)
		total += (here - last).Magnitude
		reached[step + 1] = total
		last = here
	end

	return reached, total
end

local function pace(length: number): Pace
	local settings = Config.Approach
	local ends = settings.Gather * (1 + settings.Emerge) / 2 + settings.Brake / 2
	local speed = math.min(settings.Speed, length / ends)
	local cruise = length / speed - ends
	local most = settings.Longest - settings.Gather - settings.Brake

	if cruise > most then
		speed = length / (ends + most)
		cruise = most
	end

	return { Speed = speed, Cruise = cruise, Total = settings.Gather + cruise + settings.Brake }
end

local function travelled(track: Track, elapsed: number): number
	local settings = Config.Approach
	local speed, cruise = track.Pace.Speed, track.Pace.Cruise
	local gather, brake, emerge = settings.Gather, settings.Brake, settings.Emerge

	if elapsed < gather then
		local x = math.max(elapsed, 0) / gather
		return speed * gather * (emerge * x + (1 - emerge) * (x * x * x - x * x * x * x / 2))
	end

	local gathered = speed * gather * (1 + emerge) / 2
	if elapsed < gather + cruise then return gathered + speed * (elapsed - gather) end

	local x = math.min((elapsed - gather - cruise) / brake, 1)
	return gathered + speed * cruise + speed * brake * (x - x * x * x + x * x * x * x / 2)
end

local function trackOf(plan: Plan): Track
	local made = tracks[plan]
	if made then return made end

	local reached, length = measure(plan.Path)
	made = { Points = plan.Path, Reached = reached, Length = length, Pace = pace(length) }
	tracks[plan] = made

	return made
end

local function along(plan: Plan, now: number): (Track, number)
	local track = trackOf(plan)
	local reached = track.Reached
	local distance = math.clamp(travelled(track, now - plan.Start), 0, track.Length)
	local low, high = 1, #reached

	while high - low > 1 do
		local middle = (low + high) // 2

		if reached[middle] <= distance then
			low = middle
		else
			high = middle
		end
	end

	local span = math.max(reached[high] - reached[low], 1e-6)
	return track, (low - 1 + (distance - reached[low]) / span) / STEPS
end

function Approach.Position(plan: Plan, now: number): Vector3
	local track, index = along(plan, now)
	return spline(track.Points, index)
end

function Approach.Floor(plan: Plan, now: number): number
	local _, index = along(plan, now)
	local floors = plan.Floors
	local low = math.clamp(math.floor(index) + 1, 1, #floors - 1)

	return floors[low] + (floors[low + 1] - floors[low]) * math.clamp(index + 1 - low, 0, 1)
end

function Approach.Heading(plan: Plan): Vector3
	local points = plan.Path
	local final = points[#points] - points[#points - 1]
	local level = Vector3.new(final.X, 0, final.Z)

	return if level.Magnitude > 1e-3 then level.Unit else -Vector3.zAxis
end

function Approach.Time(points: { Vector3 }): number
	local _, length = measure(points)
	return pace(length).Total
end

return Approach
