local TweenService = game:GetService("TweenService")

local Config = require("./Config")

local Blur = {}

local effect: BlurEffect? = nil
local tween: Tween? = nil

local function blurOf(camera: Camera): BlurEffect
	if effect and effect.Parent == camera then return effect end

	local made = Instance.new("BlurEffect")
	made.Name = "DeathBlur"
	made.Size = 0
	made.Parent = camera
	effect = made

	return made
end

local function to(camera: Camera, size: number, time: number, style: Enum.EasingStyle)
	local blur = blurOf(camera)

	if tween then
		tween:Cancel()
	end

	local made = TweenService:Create(blur, TweenInfo.new(time, style, Enum.EasingDirection.Out), { Size = size })
	tween = made
	made:Play()
end

function Blur.In(camera: Camera)
	to(camera, Config.Blur.Size, Config.Blur.Time, Enum.EasingStyle.Sine)
end

function Blur.Out(camera: Camera)
	if not effect then return end
	to(camera, 0, Config.Blur.Out, Enum.EasingStyle.Quad)
end

return Blur
