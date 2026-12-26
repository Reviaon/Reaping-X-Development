--[[@
	**Count**: a worn arrow of the same metal as the mouse and how many are left, beside the bow's sight
	- **Shown** for a moment when the count changes, and for as long as few are left; red at none
]]
local Ink = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Interface/Ink")

local Types = require("../../Types")

local Count = {}
Count.__index = Count

function Count.new(parent: Instance, look: Types.CountLook): any
	task.spawn(Ink.Load, { look.Image })

	return setmetatable({ Look = look, Parent = parent, Icon = Ink.Picture(parent, "Arrow", look.Image), Age = 0, Unit = 0 }, Count)
end

local function textFor(self: any, unit: number)
	if self.Unit == unit then return end

	if self.Text then
		self.Text.Label:Destroy()
	end

	self.Unit = unit
	self.Text = Ink.Text(self.Parent, "Arrows", "", self.Look.Look, unit)
	self.Count = nil
end

function Count.Step(self: any, frame: Types.SightFrame)
	local look: Types.CountLook = self.Look
	local count = frame.View.Arrows
	local unit = frame.Unit

	textFor(self, unit)

	if count ~= self.Count then
		self.Count = count
		self.Age = 0
		self.Tint = if count == 0 then Ink.Palette.Blood else Ink.Palette.White
		self.Text.Label.Text = if count then tostring(count) else ""
		self.Text.Label.TextColor3 = if count == 0 then Ink.Palette.Blood else look.Look.Color
	end

	self.Age += frame.Delta

	local staying = count ~= nil and count <= look.Low
	local alpha = if staying then 1 else 1 - math.clamp((self.Age - look.Hold) / look.Fade, 0, 1)
	local shown = if count then alpha * frame.Shown else 0
	local scale = math.max(unit, look.Least)
	local x, y = math.round(look.X * scale), math.round(look.Y * scale)

	self.Icon.Label.Position = UDim2.fromOffset(x, y)
	Ink.SetPicture(self.Icon, look.Size * scale, look.Size * scale, self.Tint or Ink.Palette.White, shown)
	Ink.SetText(self.Text, x + math.round(look.Gap * scale), UDim.new(0, y), shown)
end

return Count
