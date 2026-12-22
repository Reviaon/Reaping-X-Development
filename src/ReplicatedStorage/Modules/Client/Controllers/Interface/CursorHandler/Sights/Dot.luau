--[[@
	**Dot**: the everyday cursor, one small dot
	- **Over a button** a fine ring opens round it, and tightens while pressed
]]
local Ink = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Interface/Ink")

local Motion = require("../Motion")
local Types = require("../Types")

local Dot = {}
Dot.__index = Dot

function Dot.new(parent: Instance, look: Types.DotLook): Types.Sight
	return setmetatable({ Look = look, Ring = Ink.Arc(parent, "Ring"), Hover = 0 }, Dot) :: any
end

function Dot.Step(self: any, frame: Types.SightFrame): number
	local look: Types.DotLook = self.Look

	self.Hover = Motion.Ease(self.Hover, if frame.Hovering then 1 else 0, look.Rate, frame.Delta)

	local ring = look.Ring
	local radius = Motion.Lerp(ring.From, if frame.Pressed then ring.Pressed else ring.Radius, self.Hover)

	Ink.SetArc(self.Ring, radius * frame.Unit, 0, 360, ring.Thickness * frame.Unit, Ink.Palette.Bone, ring.Opacity * self.Hover * frame.Shown)

	return look.Core
end

return Dot
