--[[@
	**Banner**: one small line, "KILLED <name>"
	- **In:** a red block runs across and leaves the words behind it, over a hairline that runs on past the name
	- **Out:** it fades where it is
	- **Where:** it hangs from the point it is given each step (the mouse), and a newer kill pushes it a line further off and dims it
]]
local Ink = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Interface/Ink")

local Config = require("./Config")
local Types = require("./Types")

local Banner = {}

local MIDDLE = UDim.new(0.5, 0)

local function out(share: number): number
	return 1 - (1 - math.clamp(share, 0, 1)) ^ 3
end

local function shorten(name: string): string
	local length = utf8.len(name)
	if not length or length <= Config.Longest then return name end

	return string.sub(name, 1, (utf8.offset(name, Config.Longest) :: number) - 1) .. "…"
end

local function block(parent: Instance, name: string, color: Color3, order: number): Frame
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.AnchorPoint = Vector2.new(0, 0.5)
	frame.BorderSizePixel = 0
	frame.BackgroundColor3 = color
	frame.BackgroundTransparency = 1
	frame.ZIndex = order
	frame.Parent = parent

	return frame
end

function Banner.new(parent: Instance, notice: Types.Notice, unit: number): Types.Banner
	local root = Instance.new("Frame")
	root.Name = "Kill"
	root.BackgroundTransparency = 1
	root.Size = UDim2.fromOffset(0, 0)
	root.Parent = parent

	local window = block(root, "Window", Color3.new(), 1)
	window.ClipsDescendants = true

	return {
		Root = root,
		Window = window,
		Word = Ink.Text(window, "Word", Config.Text, Config.Looks.Word, unit),
		Name = Ink.Text(window, "Name", shorten(notice.Name), Config.Looks.Name, unit),
		Wipe = block(root, "Wipe", Config.Wipe.Color, 2),
		Line = block(root, "Line", Config.Line.Color, 3),
		Unit = unit,
		Age = 0,
		Slot = 0,
		Rise = 0,
		Dim = 1,
	}
end

local function span(frame: Frame, left: number, width: number, y: number, height: number, lead: number, trail: number, opacity: number)
	local from, to = width * trail, width * lead

	frame.Visible = to - from > 0.5
	frame.Position = UDim2.fromOffset(left + from, y)
	frame.Size = UDim2.fromOffset(to - from, math.max(height, 1))
	frame.BackgroundTransparency = 1 - opacity
end

local function hang(banner: Types.Banner, point: Vector2, side: number, width: number): UDim2
	local screen = (banner.Root.Parent :: ScreenGui).AbsoluteSize
	local room = width / 2 + Config.Margin * banner.Unit
	local x = if screen.X > room * 2 then math.clamp(point.X, room, screen.X - room) else screen.X / 2

	return UDim2.fromOffset(math.round(x), math.round(point.Y + side * banner.Rise * banner.Unit))
end

function Banner.Step(banner: Types.Banner, dt: number, point: Vector2, side: number): boolean
	banner.Age += dt

	local age, unit = banner.Age, banner.Unit
	local wipe, line, stack = Config.Wipe, Config.Line, Config.Stack
	local pull = 1 - math.exp(-stack.Rate * dt)
	local leave = math.clamp((age - Config.Hold) / Config.Fade, 0, 1)

	banner.Rise += (banner.Slot * stack.Step - banner.Rise) * pull
	banner.Dim += (stack.Dim ^ banner.Slot - banner.Dim) * pull

	local alpha = (1 - leave) * banner.Dim
	local start = banner.Word.Label.AbsoluteSize.X + Config.Gap * unit
	local width = start + banner.Name.Label.AbsoluteSize.X + 2
	local left = -math.round(width / 2)
	local front = out(age / wipe.Lead)

	banner.Root.Position = hang(banner, point, side, width)
	banner.Window.Position = UDim2.fromOffset(left, 0)
	banner.Window.Size = UDim2.fromOffset(width * front, Config.Size * 2 * unit)

	Ink.SetText(banner.Word, 1, MIDDLE, alpha)
	Ink.SetText(banner.Name, start + 1, MIDDLE, alpha)

	span(banner.Wipe, left, width, 0, wipe.Height * unit, front, out(age / wipe.Trail), wipe.Opacity * alpha)
	span(banner.Line, left, width + line.Past * unit, line.Drop * unit, line.Thickness * unit, out(age / line.Lead), out(age / line.Trail), line.Opacity * alpha)

	return leave < 1
end

function Banner.Destroy(banner: Types.Banner)
	banner.Root:Destroy()
end

return Banner
