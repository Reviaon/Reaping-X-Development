--[[@
	**Throw**: the dot between the same two limbs as the bow's, which close in as the arm winds up
]]
local Limbs = require("../Limbs")
local Types = require("../Types")

local Throw = {}

function Throw.new(parent: Instance, look: Types.ThrowLook): Types.Sight
	return Limbs.new(parent, look.Limbs, look.Steady)
end

return Throw
