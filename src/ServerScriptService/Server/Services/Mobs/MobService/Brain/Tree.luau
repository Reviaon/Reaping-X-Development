--[[@
	**Tree**: builds one mob kind's behaviour tree and ticks it
	- **`Trees/<Name>`** is a whole brain, read top to bottom in order of priority; a mob picks one with `tree`
	- **`Branches/<Name>`** is a named piece any tree can use: `B.Branch(name, options)`
	  - `Build(B, options)` returns its nodes
	  - `Needs` is the config it runs on (`"stance"`, `"dash.flank"`). A mob without it is built without the branch, so a tree can hold a move only one mob has at no cost to the rest
	- **Left out** is `false`: `Selector` skips it, and a `Sequence` holding it is left out too
]]
local Registry = require("../Core/Registry")
local Status = require("./Status")
local Trace = require("./Trace")

local Tree = {}

Tree.Status = Status

Tree.Nodes = Registry.new(script.Parent.Nodes, "behavior node")
Tree.Conditions = Registry.new(script.Parent.Conditions, "condition")
Tree.Actions = Registry.new(script.Parent.Actions, "action")
Tree.States = Registry.new(script.Parent.States, "state")
Tree.Branches = Registry.new(script.Parent.Branches, "branch")

local function has(config, path: string): boolean
	local value = config

	for _, key in string.split(path, ".") do
		if typeof(value) ~= "table" then return false end
		value = value[key]
	end

	return value ~= nil and value ~= false
end

local function builder(config)
	local B = {}

	function B.Branch(name: string, options: { [string]: any }?)
		local branch = Tree.Branches[name]
		if branch.Needs and not has(config, branch.Needs) then return false end

		return branch.Build(B, options or {})
	end

	return setmetatable(B, {
		__index = function(_, name)
			local node = Tree.Nodes[name]

			return function(...)
				return node.new(...)
			end
		end,
	})
end

function Tree.Build(trees: Instance, name: string, config)
	local definition = trees:FindFirstChild(name)

	if not definition or not definition:IsA("ModuleScript") then
		error(`[MobService] There is no tree named "{tostring(name)}" under {trees:GetFullName()}.`, 2)
	end

	local root = require(definition)(builder(config))

	Trace.Index(root)

	return root
end

function Tree.Tick(node, mob, dt: number): string
	Trace.Begin(mob)

	return node:Tick(mob, dt)
end

function Tree.FromResult(result: any): string
	if result == true then return Status.Success end
	if result == false or result == nil then return Status.Failure end

	return result
end

return Tree
