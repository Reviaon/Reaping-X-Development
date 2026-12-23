local Trace = require("../Trace")
local Tree = require("../Tree")

local State = {}
State.__index = State
State.Kind = "State"

function State.new(name: string, options)
	options = options or {}

	assert(Tree.States[name], name)

	return setmetatable({ Name = name, Args = options.args, Force = options.force == true }, State)
end

function State:Tick(mob)
	Trace.Chose(mob, self, mob.Machine:Request(self.Name, self.Args, self.Force, self))

	return Tree.Status.Running
end

return State
