--[[@
	**Ink**: the few plain marks the game's drawn interface is made of, with no images
	- **Marks:** `Dot`, `Stroke` (square ended), `Arc` (a whole ring at 360 degrees), `Glyph` (a tiny picture made of strokes) and `Text`; each is made once, then drawn every frame with `Set<Mark>`
	- **One look:** two colours and one typeface (`Config`), so everything drawn with it belongs together
	- **Crisp:** straight marks are whole, even pixels (or a single one, for a hairline), so nothing blurs or sits off its middle; angles are degrees clockwise from the right
]]
local Config = require("@self/Config")
local Types = require("@self/Types")

local Ink = {}

Ink.Palette = Config.Palette

local MIDDLE = Vector2.new(0.5, 0.5)
local ENUM: any = Enum

local function plate(parent: Instance, name: string): (Frame, UIStroke)
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.AnchorPoint = MIDDLE
	frame.BackgroundTransparency = 1
	frame.BorderSizePixel = 0
	frame.Visible = false

	local edge = Instance.new("UIStroke")
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	edge.LineJoinMode = Enum.LineJoinMode.Miter
	edge.Color = Config.Edge.Color
	edge.Thickness = Config.Edge.Width
	edge.Transparency = 1
	edge.Parent = frame

	frame.Parent = parent

	return frame, edge
end

local function even(size: number): number
	if size < 1.5 then return 1 end

	return math.max(math.round(size / 2) * 2, 2)
end

local function fill(frame: Frame, edge: UIStroke, color: Color3, alpha: number): boolean
	frame.Visible = alpha > Config.Hidden
	if not frame.Visible then return false end

	frame.BackgroundColor3 = color
	frame.BackgroundTransparency = 1 - alpha
	edge.Transparency = 1 - alpha * Config.Edge.Mark

	return true
end

function Ink.Dot(parent: Instance, name: string): Types.Dot
	local frame, edge = plate(parent, name)

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = frame
	edge.LineJoinMode = Enum.LineJoinMode.Round

	return { Frame = frame, Edge = edge }
end

function Ink.SetDot(dot: Types.Dot, across: number, color: Color3, alpha: number)
	if not fill(dot.Frame, dot.Edge, color, alpha) then return end

	dot.Frame.Size = UDim2.fromOffset(even(across), even(across))
end

function Ink.Stroke(parent: Instance, name: string): Types.Stroke
	local frame, edge = plate(parent, name)
	return { Frame = frame, Edge = edge }
end

function Ink.SetStroke(stroke: Types.Stroke, x: number, y: number, width: number, height: number, color: Color3, alpha: number, turn: number?, edge: number?)
	if not fill(stroke.Frame, stroke.Edge, color, alpha) then return end

	stroke.Frame.Position = if turn then UDim2.fromOffset(x, y) else UDim2.fromOffset(math.round(x), math.round(y))
	stroke.Frame.Size = UDim2.fromOffset(even(width), even(height))
	stroke.Frame.Rotation = turn or 0
	stroke.Edge.Thickness = edge or Config.Edge.Width
end

local function ring(frame: Frame, order: number, color: Color3): (UIStroke, UIGradient)
	local line = Instance.new("UIStroke")
	line.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	line.BorderStrokePosition = ENUM.BorderStrokePosition.Center
	line.ZIndex = order
	line.Color = color
	line.Parent = frame

	local sweep = Instance.new("UIGradient")
	sweep.Type = ENUM.GradientType.Conical
	sweep.TileMode = ENUM.GradientTileMode.Clamp
	sweep.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(Config.Cut, 0),
		NumberSequenceKeypoint.new((1 + Config.Cut) / 2, 1),
		NumberSequenceKeypoint.new(1, 1),
	})
	sweep.Parent = line

	return line, sweep
end

function Ink.Arc(parent: Instance, name: string): Types.Arc
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.AnchorPoint = MIDDLE
	frame.BackgroundTransparency = 1
	frame.Visible = false

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = frame

	local edge, edgeSweep = ring(frame, 1, Config.Edge.Color)
	local line, lineSweep = ring(frame, 2, Config.Palette.Bone)
	frame.Parent = parent

	return { Frame = frame, Line = line, Edge = edge, LineSweep = lineSweep, EdgeSweep = edgeSweep }
end

function Ink.SetArc(arc: Types.Arc, radius: number, middle: number, span: number, thickness: number, color: Color3, alpha: number)
	arc.Frame.Visible = alpha > Config.Hidden and span > 0 and radius > 0
	if not arc.Frame.Visible then return end

	local whole = span >= 360
	local overhang = math.deg(Config.Edge.Width / radius)

	arc.Frame.Size = UDim2.fromOffset(radius * 2, radius * 2)
	arc.Line.Thickness = thickness
	arc.Line.Color = color
	arc.Line.Transparency = 1 - alpha
	arc.Edge.Thickness = thickness + Config.Edge.Width * 2
	arc.Edge.Transparency = 1 - alpha * Config.Edge.Mark

	arc.LineSweep.Enabled = not whole
	arc.EdgeSweep.Enabled = not whole
	if whole then return end

	arc.LineSweep.Rotation = middle - span / 2
	;(arc.LineSweep :: any).Scale = span / 360
	arc.EdgeSweep.Rotation = middle - span / 2 - overhang
	;(arc.EdgeSweep :: any).Scale = math.min((span + overhang * 2) / 360, 1)
end

function Ink.Glyph(parent: Instance, name: string, look: Types.GlyphLook): Types.Glyph
	local strokes = {}

	for index in look.Strokes do
		strokes[index] = Ink.Stroke(parent, `{name}{index}`)
	end

	return { Look = look, Strokes = strokes }
end

function Ink.SetGlyph(glyph: Types.Glyph, x: number, y: number, unit: number, color: Color3, alpha: number)
	local look = glyph.Look
	local facing = math.rad(look.Turn)
	local cos, sin = math.cos(facing) * unit, math.sin(facing) * unit

	for index, stroke in glyph.Strokes do
		local along, across, length, turn = table.unpack(look.Strokes[index])

		Ink.SetStroke(
			stroke,
			math.round(x + cos * along - sin * across),
			math.round(y + sin * along + cos * across),
			length * unit,
			look.Thickness * unit,
			color,
			alpha,
			look.Turn + turn,
			look.Edge * unit
		)
	end
end

function Ink.Text(parent: Instance, name: string, text: string, look: Types.TextLook, unit: number): Types.Text
	local label = Instance.new("TextLabel")
	label.Name = name
	label.AnchorPoint = Vector2.new(0, 0.5)
	label.AutomaticSize = Enum.AutomaticSize.XY
	label.BackgroundTransparency = 1
	label.FontFace = Font.new(Config.Font, look.Weight)
	label.TextSize = look.Size * unit
	label.TextColor3 = look.Color
	label.TextTransparency = 1
	label.Text = text

	local edge = Instance.new("UIStroke")
	edge.Color = Config.Edge.Color
	edge.Thickness = Config.Edge.Width
	edge.Transparency = 1
	edge.Parent = label

	label.Parent = parent

	return { Label = label, Edge = edge }
end

function Ink.SetText(text: Types.Text, x: number, y: UDim, alpha: number)
	text.Label.Visible = alpha > Config.Hidden
	text.Label.Position = UDim2.new(UDim.new(0, x), y)
	text.Label.TextTransparency = 1 - alpha
	text.Edge.Transparency = 1 - alpha * Config.Edge.Text
end

return Ink
