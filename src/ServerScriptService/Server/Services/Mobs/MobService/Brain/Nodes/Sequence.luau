local Status = require("../Status")
local Trace = require("../Trace")

local Sequence = {}
Sequence.__index = Sequence
Sequence.Kind = "Sequence"

function Sequence.new(children)
	if table.find(children, false) then return false end

	return setmetatable({ Children = children }, Sequence)
end

function Sequence:Tick(mob, dt)
	for _, child in self.Children do
		local result = child:Tick(mob, dt)

		if result ~= Status.Success then
			if result == Status.Failure then
				Trace.Blocked(mob, self, child)
			end

			return result
		end
	end

	return Status.Success
end

return Sequence
