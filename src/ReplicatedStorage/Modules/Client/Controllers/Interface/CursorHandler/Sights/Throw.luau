--[[@
	**Throw**: the ring, opening and closing as the arm winds up
]]
local Draw = require("../Draw")
local Types = require("../Types")

local Throw = {}

function Throw.new(_: Instance, look: Types.ThrowLook): Types.Sight
	return Draw.new(look.Draw, look.Steady)
end

return Throw
