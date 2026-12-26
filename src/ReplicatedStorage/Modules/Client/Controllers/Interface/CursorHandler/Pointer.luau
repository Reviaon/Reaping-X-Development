local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local Config = require("./Config")

local Pointer = {}

local hovering = false
local locked = false
local lookedAt = 0

function Pointer.Pressed(): boolean
	return UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) or UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)
end

function Pointer.Locked(): boolean
	local mode = UserInputService.MouseBehavior

	if mode ~= Enum.MouseBehavior.LockCurrentPosition then --@ Roblox's camera while right click is held, whichever way it was before
		locked = mode == Enum.MouseBehavior.LockCenter
	end

	return locked
end

function Pointer.Touch(): boolean
	return UserInputService.PreferredInput == (Enum :: any).PreferredInput.Touch
end

local function overButton(point: Vector2): boolean
	local playerGui = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	if not playerGui then return false end

	local inset = GuiService:GetGuiInset()

	for _, found in playerGui:GetGuiObjectsAtPosition(point.X - inset.X, point.Y - inset.Y) do
		if found:IsA("GuiButton") and found.Active then return true end
	end

	return false
end

function Pointer.Hovering(point: Vector2): boolean
	if UserInputService.MouseBehavior ~= Enum.MouseBehavior.Default then return false end

	local now = os.clock()

	if now - lookedAt >= Config.HoverEvery then
		lookedAt = now
		hovering = overButton(point)
	end

	return hovering
end

return Pointer
