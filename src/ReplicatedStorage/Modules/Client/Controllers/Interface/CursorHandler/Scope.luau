--[[@
	**Scope**: the thin worn ring of the shift lock and of every aim, solid at the bottom and worn away at the top like half a scope
	- **`Open`** is how much of the top is gone: 0 is a whole ring, 1 is half of one
	- **`Gap`** is how many degrees are missing at the very bottom
	- **Wear** (`Config.Scope.Wear`) dims it unevenly round its length; it heals as the ring closes, so a whole ring is clean
	- **Shade:** a few wide faint strokes behind it make a soft shadow in place of an outline
]]
local Ink = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Interface/Ink")

local Config = require("./Config")
local Motion = require("./Motion")
local Types = require("./Types")

local Scope = {}
Scope.__index = Scope

local ENUM: any = Enum

local function stroke(frame: Frame, order: number, color: Color3): Types.ScopeStroke
	local line = Instance.new("UIStroke")
	line.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	line.BorderStrokePosition = ENUM.BorderStrokePosition.Center
	line.ZIndex = order
	line.Color = color

	local sweep = Instance.new("UIGradient")
	sweep.Type = ENUM.GradientType.Conical
	sweep.Rotation = -90
	sweep.Parent = line
	line.Parent = frame

	return { Line = line, Sweep = sweep }
end

function Scope.new(parent: Instance): any
	local frame = Instance.new("Frame")
	frame.Name = "Scope"
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.BackgroundTransparency = 1
	frame.Visible = false

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = frame

	local shades: { Types.ScopeStroke } = {}

	for index in Config.Scope.Shade do
		shades[index] = stroke(frame, index, Color3.new())
	end

	local line = stroke(frame, #shades + 1, Ink.Palette.Bone)
	frame.Parent = parent

	return setmetatable({ Frame = frame, Shades = shades, Line = line, Open = math.huge, Gap = 0 }, Scope)
end

local function solid(height: number, open: number): number
	local look = Config.Scope
	local top = look.Whole - (look.Whole - look.Half) * open
	local share = math.clamp((top - height) / look.Fade, 0, 1)

	return Motion.Smooth(share)
end

local function cleft(along: number, gap: number): number
	if gap <= 0 then return 1 end

	return Motion.Smooth((math.abs(0.5 - along) * 360 - gap / 2) / Config.Scope.GapFade + 0.5)
end

local function sweeps(open: number, gap: number): (NumberSequence, NumberSequence)
	local wear = Config.Scope.Wear
	local worn: { NumberSequenceKeypoint } = {}
	local clean: { NumberSequenceKeypoint } = {}

	for index, left in wear do
		local along = (index - 1) / (#wear - 1)
		local here = solid(math.cos(along * 2 * math.pi), open) * cleft(along, gap)

		clean[index] = NumberSequenceKeypoint.new(along, 1 - here)
		worn[index] = NumberSequenceKeypoint.new(along, 1 - here * Motion.Lerp(1, left, math.min(open, 1)))
	end

	return NumberSequence.new(worn), NumberSequence.new(clean)
end

local function cut(self: any, open: number, gap: number)
	if math.abs(self.Open - open) < Config.Scope.Notice and math.abs(self.Gap - gap) < Config.Scope.GapNotice then return end
	self.Open, self.Gap = open, gap

	local worn, clean = sweeps(open, gap)
	self.Line.Sweep.Transparency = worn

	for _, shade in self.Shades do
		shade.Sweep.Transparency = clean
	end
end

function Scope.Draw(self: any, pose: Types.Pose, unit: number, alpha: number)
	local frame: Frame = self.Frame
	local look = Config.Scope

	frame.Visible = alpha > look.Hidden and pose.Radius > 0
	if not frame.Visible then return end

	cut(self, pose.Open, pose.Gap or 0)

	frame.Size = UDim2.fromOffset(pose.Radius * 2 * unit, pose.Radius * 2 * unit)
	self.Line.Line.Thickness = look.Thickness * unit
	self.Line.Line.Transparency = 1 - alpha

	for index, shade in self.Shades do
		shade.Line.Thickness = look.Shade[index].Width * unit
		shade.Line.Transparency = 1 - alpha * look.Shade[index].Opacity
	end
end

return Scope
