--[[@
	**Lock**: the shift lock, the ring by itself in the middle of the screen
	- **Over an item in reach** it closes a little, and tightens while the mouse is pressed or a hit is marked
]]
local Motion = require("../Motion")
local Types = require("../Types")

local Lock = {}
Lock.__index = Lock

function Lock.new(_: Instance, look: Types.LockLook): Types.Sight
	return setmetatable({ Look = look, Pose = table.clone(look.Rest) }, Lock) :: any
end

function Lock.Step(self: any, frame: Types.SightFrame): Types.Pose
	local look: Types.LockLook = self.Look
	local target = if frame.Pressed then look.Pressed elseif frame.Hovering then look.Over else look.Rest

	self.Pose = Motion.Follow(self.Pose, target, look.Rate, frame.Delta)

	return self.Pose
end

return Lock
