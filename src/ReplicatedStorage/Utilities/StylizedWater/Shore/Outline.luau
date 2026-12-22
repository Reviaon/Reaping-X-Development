--!native
local Types = require("../Types")

local Outline = {}

type Link = { To: number, Taken: boolean }

local CASES: { { { number } } } = {
	{ { 4, 1 } }, { { 1, 2 } }, { { 4, 2 } }, { { 2, 3 } }, { { 4, 3 }, { 2, 1 } }, { { 1, 3 } }, { { 4, 3 } },
	{ { 3, 4 } }, { { 3, 1 } }, { { 1, 4 }, { 3, 2 } }, { { 3, 2 } }, { { 2, 4 } }, { { 2, 1 } }, { { 1, 4 } },
}

local function links(map: Types.ShoreMap): ({ [number]: Link }, { [number]: Vector2 })
	local found: { [number]: Link } = {}
	local points: { [number]: Vector2 } = {}
	local countX = map.CountX

	local function edge(x: number, z: number, side: number): number
		local axis = if side == 1 or side == 3 then 0 else 1
		local cx = if side == 2 then x + 1 else x
		local cz = if side == 3 then z + 1 else z
		local key = (cz * countX + cx) * 2 + axis

		if not points[key] then
			local cut = map.Cuts[key] or 0.5
			points[key] = Vector2.new(
				(cx + (if axis == 0 then cut else 0)) * map.StepX - map.HalfX,
				(cz + (if axis == 1 then cut else 0)) * map.StepZ - map.HalfZ
			)
		end

		return key
	end

	for z = 0, map.CountZ - 2 do
		for x = 0, countX - 2 do
			local case = (if map:Solid(x, z) then 1 else 0)
				+ (if map:Solid(x + 1, z) then 2 else 0)
				+ (if map:Solid(x + 1, z + 1) then 4 else 0)
				+ (if map:Solid(x, z + 1) then 8 else 0)
			local cuts = CASES[case]

			if cuts then
				for _, cut in cuts do
					found[edge(x, z, cut[1])] = { To = edge(x, z, cut[2]), Taken = false }
				end
			end
		end
	end

	return found, points
end

local function resample(line: { Vector2 }, closed: boolean, spacing: number): ({ Vector2 }, number)
	local total = 0

	for index = 2, #line do
		total += (line[index] - line[index - 1]).Magnitude
	end

	local count = math.max(if closed then 6 else 2, math.round(total / spacing))
	local step = total / count
	local made: { Vector2 } = { line[1] }
	local walked, target = 0, step

	for index = 2, #line do
		local from, to = line[index - 1], line[index]
		local length = (to - from).Magnitude

		while #made < count and walked + length >= target do
			table.insert(made, from:Lerp(to, (target - walked) / length))
			target += step
		end

		walked += length
	end

	if not closed then
		table.insert(made, line[#line])
	end

	return made, total
end

local function smooth(line: { Vector2 }, closed: boolean, amount: number): { Vector2 }
	local count = #line
	local made = table.create(count)

	for index, point in line do
		local before = line[index - 1] or (if closed then line[count] else nil)
		local after = line[index + 1] or (if closed then line[1] else nil)

		made[index] = if before and after then point:Lerp((before + after) / 2, amount) else point
	end

	return made
end

function Outline.Trace(map: Types.ShoreMap, spacing: number, least: number, rounding: number): { Types.ShoreLine }
	local found, points = links(map)
	local heads: { [number]: boolean } = {}
	local lines: { Types.ShoreLine } = {}

	for key in found do
		heads[key] = true
	end
	for _, link in found do
		heads[link.To] = nil
	end

	local function walk(start: number)
		local link = found[start]
		if not link or link.Taken then return end

		local line = { points[start] }
		local key = start

		while link and not link.Taken do
			link.Taken = true
			key = link.To
			table.insert(line, points[key])
			link = found[key]
		end

		local closed = key == start
		local made, length = resample(line, closed, spacing)

		if length >= least and #made >= 2 then
			table.insert(lines, { Points = smooth(made, closed, rounding), Closed = closed, Length = length })
		end
	end

	for key in heads do
		walk(key)
	end
	for key in found do
		walk(key)
	end

	return lines
end

return Outline
