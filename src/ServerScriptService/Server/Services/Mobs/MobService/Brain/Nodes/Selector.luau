local Status = require("../Status")

local Selector = {}
Selector.__index = Selector
Selector.Kind = "Selector"

function Selector.new(children)
	local kept = {}

	for _, child in children do
		if child then
			table.insert(kept, child)
		end
	end

	return if #kept > 0 then setmetatable({ Children = kept }, Selector) else false
end

function Selector:Tick(mob, dt)
	for _, child in self.Children do
		local result = child:Tick(mob, dt)

		if result ~= Status.Failure then
			return result
		end
	end

	return Status.Failure
end

return Selector
