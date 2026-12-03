local UserInputService = game:GetService("UserInputService")

local Config = require("./Config")

local Point = {}

local shown: Vector2? = nil
local behavior: Enum.MouseBehavior? = nil
local armedUntil = 0

function Point.Resolve(): (Vector2, boolean)
	local point = UserInputService:GetMouseLocation()
	local mode = UserInputService.MouseBehavior
	local now = os.clock()
	local last = shown

	if behavior ~= nil and mode ~= behavior then
		armedUntil = now + Config.RevealWindow
	end

	local jumped = now <= armedUntil and last ~= nil and (point - last).Magnitude > Config.RevealJump

	if jumped then
		armedUntil = 0
	end

	shown = point
	behavior = mode

	return point, jumped
end

function Point.Current(): Vector2?
	return shown
end

function Point.Reset()
	shown = nil
	behavior = nil
	armedUntil = 0
end

return Point
