local TweenService = game:GetService("TweenService")

local Config = require("./Config")
local Types = require("./Types")

type Mark = {
	Part: BasePart,
	Sole: Frame,
	Tween: Tween?,
}

local Marks = {}

local pool: { Mark } = {}
local nextIndex = 0

local function find(root: Instance, path: { string }): Instance?
	local found: Instance? = root

	for _, segment in path do
		found = found and found:FindFirstChild(segment)
	end

	return found
end

local function make(parent: Instance): Mark
	local settings = Config.Marks

	local part = Instance.new("Part")
	part.Name = "Footprint"
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Transparency = 1
	part.Size = Vector3.new(1, settings.Thickness, 1)

	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Top
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = settings.PixelsPerStud
	gui.LightInfluence = 1
	gui.Parent = part

	local sole = Instance.new("Frame")
	sole.Size = UDim2.fromScale(1, 1)
	sole.BorderSizePixel = 0
	sole.BackgroundTransparency = 1
	sole.Parent = gui

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(settings.Roundness, 0)
	corner.Parent = sole

	part.Parent = parent

	return { Part = part, Sole = sole }
end

local function take(): Mark?
	local settings = Config.Marks

	if #pool < settings.Pool then
		local parent = find(workspace, Config.Visuals)
		if not parent then return nil end

		local mark = make(parent)
		table.insert(pool, mark)
		nextIndex = #pool

		return mark
	end

	nextIndex = nextIndex % #pool + 1

	return pool[nextIndex]
end

local function shade(color: Color3, by: number): Color3
	return Color3.new(color.R * by, color.G * by, color.B * by)
end

function Marks.Leave(leg: BasePart, ground: Types.Ground, heading: Vector3)
	local settings = Config.Marks
	if not settings.Materials[ground.Material] then return end

	local mark = take()
	if not mark then return end

	local up = ground.Normal
	local facing = leg.CFrame.LookVector
	local forward = facing - up * facing:Dot(up)

	if forward.Magnitude < 1e-3 then
		forward = heading - up * heading:Dot(up)
	end

	if forward.Magnitude < 1e-3 then
		forward = up:Cross(Vector3.xAxis)
	end

	local part = mark.Part
	local position = ground.Position + up * (settings.Thickness / 2 + settings.Lift)

	part.Size = Vector3.new(leg.Size.X * settings.Scale.X, settings.Thickness, leg.Size.Z * settings.Scale.Y)
	part.CFrame = CFrame.lookAt(position, position + forward.Unit, up)

	if mark.Tween then
		mark.Tween:Cancel()
	end

	local sole = mark.Sole
	sole.BackgroundColor3 = shade(ground.Color, settings.Shade)
	sole.BackgroundTransparency = settings.Transparency

	local tween = TweenService:Create(sole, TweenInfo.new(settings.Fade, Enum.EasingStyle.Linear, Enum.EasingDirection.In, 0, false, settings.Hold), { BackgroundTransparency = 1 })
	mark.Tween = tween
	tween:Play()
end

return Marks
