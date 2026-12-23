--[[@
	**Trace**: why each mob is doing what it does, for `ai why` and `ai moves`
	- **Labels:** when a tree is built, every node gets a readable `Label`, and every state the `Route` of checks that must pass to reach it, so naming a reason costs nothing while the game runs
	- **Each think** starts over: the branches passed over with the check that blocked each, then the state chosen and whether the mob was free to take it
	- **A check** may return a second value saying what blocked it: a string, or a table of them by name (`Conditions/Hunter/AbilityReady`)
	- **History:** the last `Inspect/Config.History` states entered, with what sent it there: a tree's route, or the name a service gave `Machine:Request`
	- **Tally:** how often each kind of mob entered each state since `ai moves` was last asked
]]
local InspectConfig = require("../Inspect/Config")

local Trace = {}

export type Node = {
	Kind: string?,
	Name: string?,
	Args: { [string]: any }?,
	Child: Node?,
	Children: { Node }?,
	Label: string?,
	Route: string?,
}

export type Note = string | { [string]: string }
export type Entry = { At: number, Name: string, Label: string?, By: string }
export type Trace = {
	Count: number,
	Branches: { Node },
	Checks: { Node },
	Notes: { Note | boolean },
	Note: Note?,
	Chosen: Node?,
	Refused: string?,
	History: { Entry },
}

local ORDERED = "Sequence"

local tally: { [string]: { [string]: number } } = {}
local tallied = os.clock()

local function argsText(args: { [string]: any }?): string
	local words = {}

	for key, value in args or {} :: { [string]: any } do
		table.insert(words, if value == true then key else tostring(value))
	end

	table.sort(words)

	return if #words > 0 then " " .. table.concat(words, " ") else ""
end

local function goals(node: Node, into: { string }): { string }
	if node.Kind == "State" then
		table.insert(into, node.Label :: string)
	end

	for _, child in node.Children or {} :: { Node } do
		goals(child, into)
	end

	if node.Child then
		goals(node.Child, into)
	end

	return into
end

local function index(node: Node, route: { string })
	if node.Name then
		node.Label = node.Name .. argsText(node.Args)
	end

	if node.Kind == "State" then
		node.Route = if #route > 0 then table.concat(route, ", ") else "nothing else to do"
	end

	if node.Child then
		index(node.Child, route)
		node.Label = `{node.Kind} {node.Child.Label}`
	end

	local children = node.Children
	if not children then return end

	local passed = table.clone(route)

	for _, child in children do
		index(child, passed)

		if node.Kind == ORDERED and not child.Children then
			table.insert(passed, child.Label :: string)
		end
	end

	node.Label = table.concat(goals(node, {}), " / ")
end

function Trace.Index(root: any)
	index(root, {})
end

function Trace.new(): Trace
	return { Count = 0, Branches = {}, Checks = {}, Notes = {}, Note = nil, Chosen = nil, Refused = nil, History = {} }
end

function Trace.Begin(mob)
	local trace: Trace = mob.Trace

	trace.Count = 0
	trace.Chosen = nil
	trace.Refused = nil
end

function Trace.Blocked(mob, branch: any, check: any)
	if check.Children then return end

	local trace: Trace = mob.Trace
	local count = trace.Count + 1

	trace.Count = count
	trace.Branches[count] = branch
	trace.Checks[count] = check
	trace.Notes[count] = if check.Kind == "Condition" and trace.Note then trace.Note else false
end

function Trace.Chose(mob, node: any, accepted: boolean)
	local trace: Trace = mob.Trace

	trace.Chosen = node
	trace.Refused = if accepted then nil else mob.Machine.Name
end

function Trace.Entered(mob, name: string, label: string?, by: any)
	local history: { Entry } = mob.Trace.History
	local full = if label then `{name} {label}` else name
	local counts = tally[mob.Name] or {}

	tally[mob.Name] = counts
	counts[full] = (counts[full] or 0) + 1

	table.insert(history, {
		At = os.clock(),
		Name = name,
		Label = label,
		By = if typeof(by) == "table" then by.Route else by or "a service",
	})

	if #history > InspectConfig.History then
		table.remove(history, 1)
	end
end

function Trace.Tally(): ({ [string]: { [string]: number } }, number)
	local counts, seconds = tally, os.clock() - tallied

	tally = {}
	tallied = os.clock()

	return counts, seconds
end

return Trace
