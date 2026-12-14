local Players = game:GetService("Players")

local Config = require("./Config")

local Icon = {}

local gui: BillboardGui? = nil
local image: ImageLabel? = nil
local label: TextLabel? = nil
local shown = 0

local function build(): BillboardGui
	if gui and gui.Parent then return gui end

	local settings = Config.Icon
	local made = Instance.new("BillboardGui")
	made.Name = "StealthIcon"
	made.Size = UDim2.fromScale(settings.Size, settings.Size)
	made.StudsOffsetWorldSpace = Vector3.new(0, settings.Height, 0)
	made.AlwaysOnTop = true
	made.LightInfluence = 0
	made.ResetOnSpawn = false
	made.Enabled = false

	local picture = Instance.new("ImageLabel")
	picture.Name = "Icon"
	picture.BackgroundTransparency = 1
	picture.Size = UDim2.fromScale(1, 1)
	picture.Image = settings.Image
	picture.ImageColor3 = settings.Color
	picture.ScaleType = Enum.ScaleType.Fit
	picture.Visible = settings.Image ~= ""
	picture.Parent = made

	local text = Instance.new("TextLabel")
	text.Name = "Fallback"
	text.BackgroundTransparency = 1
	text.Size = UDim2.fromScale(1, 1)
	text.Text = settings.Fallback
	text.TextColor3 = settings.Color
	text.TextScaled = true
	text.Font = Enum.Font.GothamBold
	text.Visible = settings.Image == ""
	text.Parent = made

	made.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	gui, image, label = made, picture, text

	return made
end

function Icon.Step(deltaTime: number, hidden: boolean, root: BasePart?)
	local rate = if Config.Fade > 0 then deltaTime / Config.Fade else math.huge
	local target = if hidden and root then 1 else 0

	shown = math.clamp(shown + math.clamp(target - shown, -rate, rate), 0, 1)

	if shown <= 0 and not gui then return end

	local made = build()
	made.Adornee = root
	made.Enabled = shown > 0 and root ~= nil

	local transparency = 1 - (1 - Config.Icon.Transparency) * shown

	if image then
		image.ImageTransparency = transparency
	end

	if label then
		label.TextTransparency = transparency
	end
end

return Icon
