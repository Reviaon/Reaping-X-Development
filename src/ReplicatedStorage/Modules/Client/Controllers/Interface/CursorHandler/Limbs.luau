--[[@
	**Limbs**: the two curved strokes round the dot that every drawn weapon's sight shares
	- **Closing in** means the shot is being readied; still, close and at their brightest means it is ready
	- **Loading:** they are short and dim with nothing to shoot, and grow back as the next shot is made ready
]]
local Ink = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Interface/Ink")

local Draw = require("./Draw")
local Motion = require("./Motion")
local Types = require("./Types")

local Limbs = {}
Limbs.__index = Limbs

function Limbs.new(parent: Instance, look: Types.LimbsLook, steady: number): any
	return setmetatable({
		Look = look,
		Draw = Draw.new(look, steady),
		Left = Ink.Arc(parent, "LeftLimb"),
		Right = Ink.Arc(parent, "RightLimb"),
	}, Limbs)
end

function Limbs.Kick(self: any)
	self.Draw:Kick()
end

function Limbs.Step(self: any, frame: Types.SightFrame): number
	local look: Types.LimbsLook = self.Look
	local draw = self.Draw
	local unit = frame.Unit

	draw:Step(frame)

	local span = Motion.Lerp(look.Span.Bare, Motion.Lerp(look.Span.Rest, look.Span.Drawn, draw.Drawn), draw.Loaded)
	local alpha = draw.Opacity * frame.Shown

	Ink.SetArc(self.Left, draw.Out * unit, 180, span, look.Thickness * unit, Ink.Palette.Bone, alpha)
	Ink.SetArc(self.Right, draw.Out * unit, 0, span, look.Thickness * unit, Ink.Palette.Bone, alpha)

	return look.Core
end

return Limbs
