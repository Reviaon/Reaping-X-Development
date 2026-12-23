local Trace = require("../../Brain/Trace")

local Verb = { Selects = false }

local function living(mobs): { [string]: number }
	local counts = {}

	for mob in mobs do
		if not mob.Dead then
			counts[mob.Name] = (counts[mob.Name] or 0) + 1
		end
	end

	return counts
end

function Verb.Run(_, context): string
	local tally, seconds = Trace.Tally()
	local alive = living(context.Mobs)
	local lines = { string.format("moves in the last %.0fs, and per minute", seconds) }

	for kind, counts in tally do
		local moves = {}

		for label, count in counts do
			table.insert(moves, { Label = label, Count = count })
		end

		table.sort(moves, function(a, b)
			return if a.Count == b.Count then a.Label < b.Label else a.Count > b.Count
		end)

		table.insert(lines, `{kind} ({alive[kind] or 0} alive)`)

		for _, move in moves do
			table.insert(lines, string.format("    %s: %d, %.1f/min", move.Label, move.Count, move.Count / math.max(seconds, 1) * 60))
		end
	end

	return table.concat(lines, "\n")
end

return Verb
