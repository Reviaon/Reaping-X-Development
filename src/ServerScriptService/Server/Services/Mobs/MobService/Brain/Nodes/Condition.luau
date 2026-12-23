local Tree = require("../Tree")

local Condition = {}
Condition.__index = Condition
Condition.Kind = "Condition"

function Condition.new(name: string, args)
	return setmetatable({ Name = name, Check = Tree.Conditions[name], Args = args or {} }, Condition)
end

function Condition:Tick(mob)
	local passed, note = self.Check(mob, self.Args)
	if passed then return Tree.Status.Success end

	mob.Trace.Note = note

	return Tree.Status.Failure
end

return Condition
