--[[@
	**Sliver**: a short straight line in the cursor's worn metal, dimmed unevenly along its length (`Config.Sliver.Wear`), with a soft shadow in place of an outline
	- **`Turn`** is the way it runs, in quarter turns' degrees: 0 right, 90 down, 180 left; it is brightest where it starts
]]
local Ink = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Interface/Ink")

local Config = require("./Config")

local Sliver = {}
Sliver.__index = Sliver

local function worn(parent: Instance, turn: number)
	local wear = Config.Sliver.Wear
	local points: { NumberSequenceKeypoint } = {}

	for index, left in wear do
		points[index] = NumberSequenceKeypoint.new((index - 1) / (#wear - 1), 1 - left)
	end

	local gradient = Instance.new("UIGradient")
	gradient.Rotation = turn
	gradient.Transparency = NumberSequence.new(points)
	gradient.Parent = parent
end

function Sliver.Shade(frame: Frame): { UIStroke }
	local shades: { UIStroke } = {}

	for index, look in Config.Sliver.Shade do
		local shade = Instance.new("UIStroke")
		shade.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		shade.LineJoinMode = Enum.LineJoinMode.Round
		shade.Color = Color3.new()
		shade.Thickness = look.Width
		shade.Transparency = 1
		shade.ZIndex = -index
		shade.Parent = frame

		shades[index] = shade
	end

	return shades
end

function Sliver.Cast(shades: { UIStroke }, alpha: number)
	for index, shade in shades do
		shade.Transparency = 1 - alpha * Config.Sliver.Shade[index].Opacity
	end
end

function Sliver.new(parent: Instance, name: string, turn: number): any
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.BackgroundColor3 = Ink.Palette.Bone
	frame.BorderSizePixel = 0
	frame.Visible = false

	worn(frame, turn)

	local shades = Sliver.Shade(frame)
	frame.Parent = parent

	return setmetatable({ Frame = frame, Shades = shades }, Sliver)
end

function Sliver.Draw(self: any, x: number, y: number, width: number, height: number, alpha: number)
	local frame: Frame = self.Frame
	local across, down = math.round(width), math.round(height)

	frame.Visible = alpha > Config.Sliver.Hidden and across > 0 and down > 0
	if not frame.Visible then return end

	frame.Position = UDim2.fromOffset(math.round(x), math.round(y))
	frame.Size = UDim2.fromOffset(across, down)
	frame.BackgroundTransparency = 1 - alpha
	Sliver.Cast(self.Shades, alpha)
end

return Sliver
