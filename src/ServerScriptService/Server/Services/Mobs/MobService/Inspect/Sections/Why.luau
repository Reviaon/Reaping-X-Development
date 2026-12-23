local Rolls = require("../../Brain/Rolls")

local Section = {}

local function noteText(note): string
	if typeof(note) == "string" then return `: {note}` end
	if typeof(note) ~= "table" then return "" end

	local parts = {}

	for name, reason in note do
		table.insert(parts, `{name} {reason}`)
	end

	table.sort(parts)

	return if #parts > 0 then `: {table.concat(parts, ", ")}` else ""
end

function Section.Brief(mob): string?
	local latest = mob.Trace.History[#mob.Trace.History]
	return if latest then latest.Label else nil
end

function Section.Report(mob, now: number): { string }
	local trace = mob.Trace
	local chosen = trace.Chosen
	local lines = {}

	if not chosen then
		table.insert(lines, "nothing chosen yet")
	elseif trace.Refused then
		table.insert(lines, `wants {chosen.Label}, held by {trace.Refused}`)
	else
		table.insert(lines, `{chosen.Label}, because {chosen.Route}`)
	end

	local plain = {}

	for index = 1, trace.Count do
		local goal, check, note = trace.Branches[index].Label, trace.Checks[index].Label, noteText(trace.Notes[index])

		if note ~= "" then
			table.insert(lines, `not {goal}: {check}{note}`)
		else
			table.insert(plain, `{goal} ({check})`)
		end
	end

	if #plain > 0 then
		table.insert(lines, `also ruled out: {table.concat(plain, ", ")}`)
	end

	for _, roll in Rolls.Describe(mob, now) do
		table.insert(lines, `roll: {roll}`)
	end

	local history = trace.History

	for index = #history, 1, -1 do
		local entry = history[index]
		local following = history[index + 1]
		local lasted = (if following then following.At else now) - entry.At
		local label = if entry.Label then `{entry.Name} {entry.Label}` else entry.Name

		table.insert(lines, string.format("%.1fs ago %s for %.1fs, because %s", now - entry.At, label, lasted, entry.By))
	end

	return lines
end

return Section
