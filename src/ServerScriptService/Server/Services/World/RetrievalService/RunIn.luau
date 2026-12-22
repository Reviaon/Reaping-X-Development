local Border = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Border")

local Config = require("./Config")
local Sky = require("./Sky")
local Types = require("./Types")

local RunIn = {}

local function flat(vector: Vector3): Vector3
	return Vector3.new(vector.X, 0, vector.Z)
end

local function bezier(a: Vector3, b: Vector3, c: Vector3, d: Vector3, s: number): Vector3
	local u = 1 - s
	return a * (u * u * u) + b * (3 * u * u * s) + c * (3 * u * s * s) + d * (s * s * s)
end

local function turned(direction: Vector3, angle: number): Vector3
	return CFrame.Angles(0, angle, 0):VectorToWorldSpace(direction)
end

local function hooked(hover: Vector3, final: Vector3, side: number, hook: number): ({ Vector3 }, Vector3)
	local radius = Config.RunIn.Radius
	local growth = math.log(radius.Max / radius.Min) / (radius.Max - radius.Min)
	local length = hook / growth
	local points = { flat(hover) }
	local here, heading = flat(hover), final

	for step = 1, 60 do
		local share = (step - 0.5) / 60
		local gap = length / 60
		local bend = gap / (radius.Min + (radius.Max - radius.Min) * share)

		heading = turned(heading, bend * side / 2)
		here -= heading * gap
		heading = turned(heading, bend * side / 2)
		table.insert(points, 1, here)
	end

	return points, heading
end

local function shape(spawn: Vector3, hover: Vector3, side: number, hook: number, weave: number): { Vector3 }
	local start = flat(spawn)
	local toward = flat(hover - spawn).Unit
	local final = turned(toward, -hook * side)
	local round, entering = hooked(hover, final, side, hook)

	for _ = 1, 8 do
		local wanted = (round[1] - start).Unit
		final = turned(final, math.atan2(entering:Cross(wanted).Y, entering:Dot(wanted)))
		round, entering = hooked(hover, final, side, hook)
	end

	local length = (round[1] - start).Magnitude
	local across = entering:Cross(Vector3.yAxis) * (side * length * weave)
	local one = start + entering * (length * 0.4) + across
	local two = round[1] - entering * (length * 0.4)
	local fine = {}

	for step = 0, 59 do
		table.insert(fine, bezier(start, one, two, round[1], step / 60))
	end

	table.move(round, 1, #round, #fine + 1, fine)

	return fine
end

local function even(fine: { Vector3 }): { Vector3 }
	local total = 0

	for index = 2, #fine do
		total += (fine[index] - fine[index - 1]).Magnitude
	end

	local count = math.max(math.round(total / Config.RunIn.Spacing), 5)
	local gap = total / count
	local points = { fine[1] }
	local passed = 0

	for index = 2, #fine do
		local from, to = fine[index - 1], fine[index]
		local length = (to - from).Magnitude

		while #points < count and passed + length >= gap * #points do
			table.insert(points, from:Lerp(to, (gap * #points - passed) / math.max(length, 1e-6)))
		end

		passed += length
	end

	table.insert(points, fine[#fine])

	return points
end

local function floorsOf(points: { Vector3 }, top: number, body: Vector3): { number }
	local floors = {}

	for index, point in points do
		local facing = flat((points[index + 1] or point) - (points[index - 1] or point))
		floors[index] = Sky.Floor(Vector3.new(point.X, top, point.Z), facing, Config.RunIn.Footprint) or body.Y
	end

	floors[#floors] = body.Y

	return floors
end

local function ease(low: { number }, gap: number, hover: number): ({ number }, number)
	local settings = Config.RunIn
	local count = #low
	local made, over = {}, 0

	for _, slope in settings.Steepest do
		made = table.clone(low)

		for index = 2, count - 1 do
			made[index] = math.max(made[index], made[index - 1] - slope * gap)
		end

		for index = count - 2, 1, -1 do
			made[index] = math.max(made[index], made[index + 1] - settings.Steepest[1] * gap)
		end

		over = math.max(made[count - 1] - hover - slope * gap, 0)
		if over <= 0 then break end
	end

	return made, over
end

local function heights(points: { Vector3 }, floors: { number }, spawn: number, hover: number): ({ number }, number)
	local settings = Config.RunIn
	local count = #points
	local gap = (points[2] - points[1]).Magnitude
	local made = {}
	local from, crest = spawn, 1

	for index = 1, math.min(settings.Rim, count - settings.Close) do
		if floors[index] + settings.Clear > from then
			from, crest = floors[index] + settings.Clear, index
		end
	end

	for index = 1, count do
		local under = math.max(floors[index], floors[math.max(index - 1, 1)], floors[math.min(index + 1, count)])
		made[index] = math.max(under + settings.Clear, from - settings.Dive * gap * math.max(index - crest, 0), hover - settings.Climb * gap * (count - index))
	end

	made[count - 1] = math.max(made[count - 1], hover + settings.Sink)
	made[count] = hover

	return ease(made, gap, hover)
end

local function strays(points: { Vector3 }, centre: Vector3?, radius: number?): number
	if not centre or not radius then return 0 end

	local settings = Config.RunIn
	local worst = 0

	for index = settings.Outside + 1, #points do
		worst = math.max(worst, (points[index] - centre).Magnitude + settings.Margin - radius)
	end

	return worst
end

function RunIn.Plan(random: Random, spawn: Vector3, hover: Vector3, body: Vector3, now: number): Types.RunIn
	local settings = Config.RunIn
	local centre, radius = Border.At(now)
	local first = if random:NextNumber() < 0.5 then -1 else 1
	local hook = math.rad(random:NextNumber(settings.Hook.Min, settings.Hook.Max))
	local weave = random:NextNumber(settings.Weave.Min, settings.Weave.Max)
	local top = math.max(spawn.Y, hover.Y + settings.Look)

	local best: Types.RunIn = { Path = {}, Floors = {} }
	local least = math.huge

	for _, share in settings.Tries do
		for _, side in { first, -first } do
			local points = even(shape(spawn, hover, side, hook * share, weave * share))
			local floors = floorsOf(points, top, body)
			local levels, over = heights(points, floors, spawn.Y, hover.Y)
			local high, close = 0, math.max(#points - settings.Close, 1)

			for index, point in points do
				points[index] = Vector3.new(point.X, levels[index], point.Z)

				if index >= close then
					high += (levels[index] - hover.Y) / (#points - close + 1)
				end
			end

			local cost = (strays(points, centre, radius) + over) * settings.Stray + high + (1 - share) * settings.Plain

			if cost < least then
				best, least = { Path = points, Floors = floors }, cost
			end
		end
	end

	return best
end

return RunIn
