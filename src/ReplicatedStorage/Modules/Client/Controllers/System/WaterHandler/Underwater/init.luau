local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Jloader = require("@game/ReplicatedStorage/JLoader")
local Config = require("./Config")
local Field = require("@self/Field")

local Underwater = {}

local under = false

local function below(): boolean
	local camera = workspace.CurrentCamera
	if not camera or Jloader.GlobalFunctions.Water.Dry(Players.LocalPlayer.Character) then return false end

	local _, _, depth = Jloader.GlobalFunctions.Water.At(camera.CFrame.Position, 0)

	return depth ~= nil and depth > Config.Underwater.Depth
end

local function tick()
	local now = below()
	if now == under then return end

	under = now

	local environment = Jloader.GetHandler("EnvironmentHandler")

	if environment and environment.Overlay then
		environment:Overlay(Config.Underwater.Key, if now then Config.Underwater.Overlay else nil)
	end

	if now then
		Field.Enter()
	else
		Field.Exit()
	end
end

function Underwater.Under(): boolean
	return under
end

function Underwater.Run()
	RunService.Heartbeat:Connect(tick)
end

return Underwater
