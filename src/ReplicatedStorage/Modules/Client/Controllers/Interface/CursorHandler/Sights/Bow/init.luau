--[[@
	**Bow**: the dot between two limbs, which close in and bend round it as the bow is drawn
	- **Arrows left** (`Count`) are an arrow and a number beside it
]]
local Count = require("@self/Count")
local Limbs = require("../Limbs")
local Types = require("../Types")

local Bow = {}
Bow.__index = Bow

function Bow.new(parent: Instance, look: Types.BowLook): Types.Sight
	return setmetatable({ Limbs = Limbs.new(parent, look.Limbs, look.Steady), Count = Count.new(parent, look.Count) }, Bow) :: any
end

function Bow.Kick(self: any)
	self.Limbs:Kick()
end

function Bow.Step(self: any, frame: Types.SightFrame): number
	self.Count:Step(frame)

	return self.Limbs:Step(frame)
end

return Bow
