local Players = game:GetService("Players")

local Config = require("./Config")

local Screen = {}

local gui: ScreenGui? = nil

function Screen.Gui(): ScreenGui
	if gui then return gui end

	local made = Instance.new("ScreenGui")
	made.Name = Config.Screen.Name
	made.IgnoreGuiInset = true
	made.ResetOnSpawn = false
	made.DisplayOrder = Config.Screen.Order
	made.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	made.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

	gui = made
	return made
end

function Screen.Unit(size: Vector2): number
	return math.max(size.Y / Config.Screen.Reference, Config.Screen.Least)
end

return Screen
