--[[@
	**Rail**: what the bow's sight puts round the ring's cup as the string is pulled, each part at its own share of the pull (`Config.Sights.Bow.Rail`)
	- **Dot:** where the arrow is pointed
	- **Arms:** run out level from the cup's two ends for as long as the string is being pulled
	- **Drop marks:** only for a weapon with `drop_marks`, one for each, each sliding down from the one above to where the arrow has fallen to by that distance. One that would touch the cup is left out
]]
local Ink = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Interface/Ink")

local Motion = require("../../Motion")
local Sliver = require("../../Sliver")
local Types = require("../../Types")

local Rail = {}
Rail.__index = Rail

local function dotIn(parent: Instance): (Frame, { UIStroke })
	local dot = Instance.new("Frame")
	dot.Name = "Dot"
	dot.AnchorPoint = Vector2.new(0.5, 0.5)
	dot.BackgroundColor3 = Ink.Palette.Bone
	dot.BorderSizePixel = 0
	dot.Visible = false

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = dot

	local shades = Sliver.Shade(dot)
	dot.Parent = parent

	return dot, shades
end

function Rail.new(parent: Instance, look: Types.RailLook): any
	local dot, shades = dotIn(parent)
	local marks = {}

	for index, shape in look.Marks do
		marks[index] = Sliver.new(parent, `Drop{index}`, if shape.Height > shape.Width then 90 else 0)
	end

	return setmetatable({
		Look = look,
		Dot = dot,
		DotShades = shades,
		Left = Sliver.new(parent, "Left", 180),
		Right = Sliver.new(parent, "Right", 0),
		Marks = marks,
		Drops = nil,
	}, Rail)
end

local function follow(self: any, seen: { number }?, dt: number)
	if not seen then return end

	local known: { number }? = self.Drops
	local share = if known and #known == #seen then math.exp(-self.Look.Follow * dt) else 0
	local drops: { number } = {}

	for index, drop in seen do
		drops[index] = if known and share > 0 then Motion.Lerp(drop, known[index], share) else drop
	end

	self.Drops = drops
end

local function drawDot(self: any, stand: Types.RailStand)
	local look: Types.RailLook = self.Look
	local dot: Frame = self.Dot
	local across = look.Dot * stand.Unit * Motion.Out(Motion.Span(stand.Pull, look.DotIn))

	dot.Visible = stand.Alpha > 0.01 and across >= 1
	if not dot.Visible then return end

	dot.Size = UDim2.fromOffset(across, across)
	dot.BackgroundTransparency = 1 - stand.Alpha
	Sliver.Cast(self.DotShades, stand.Alpha)
end

local function drawArms(self: any, stand: Types.RailStand, thick: number, alpha: number)
	local look: Types.RailLook = self.Look
	local unit = stand.Unit
	local grown = Motion.Out(Motion.Span(stand.Pull, look.ArmsIn))
	local length = math.round(look.Arm * grown * unit)
	local from = math.round((stand.Radius + look.ArmGap) * unit)
	local y = -math.round(look.ArmLift * unit) - thick / 2

	self.Right:Draw(from, y, length, thick, alpha * grown)
	self.Left:Draw(-from - length, y, length, thick, alpha * grown)
end

local function drawMarks(self: any, stand: Types.RailStand, thick: number, alpha: number)
	local look: Types.RailLook = self.Look
	local unit = stand.Unit
	local above = look.Clear * unit

	for index, mark in self.Marks do
		local shape = look.Marks[index]
		local drop: number? = self.Drops and self.Drops[index]
		local grown = Motion.Out(Motion.Span(stand.Pull, { From = look.MarksFrom + look.MarksEvery * (index - 1), Lasts = look.MarksLast }))
		local clear = if drop then math.clamp((drop / unit - look.Clear) / look.ClearFade, 0, 1) else 0
		local at = if drop then Motion.Lerp(above, drop, grown) else above
		local upright = shape.Height > shape.Width
		local width = if upright then thick else math.max(math.round(shape.Width * Motion.Lerp(look.Small, 1, grown) * unit / 2) * 2, 2)
		local height = if upright then shape.Height * grown * unit else thick
		local y = at + look.Fall * stand.Push * unit - (if upright then 0 else thick / 2)

		mark:Draw(-(width // 2), y, width, height, alpha * math.min(grown * 1.6, 1) * clear)

		if drop then
			above = drop
		end
	end
end

function Rail.Draw(self: any, stand: Types.RailStand, drops: { number }?)
	local look: Types.RailLook = self.Look
	local ready = Motion.Smooth(Motion.Span(stand.Pull, look.ReadyIn))
	local alpha = stand.Alpha * Motion.Lerp(look.Dim, 1, ready)
	local thick = math.max(math.round(look.Thickness * stand.Unit), 1)

	follow(self, drops, stand.Delta)
	drawDot(self, stand)
	drawArms(self, stand, thick, alpha)
	drawMarks(self, stand, thick, alpha)
end

return Rail
