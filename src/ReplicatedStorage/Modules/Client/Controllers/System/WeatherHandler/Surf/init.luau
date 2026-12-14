local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Jloader = require(ReplicatedStorage:WaitForChild("JLoader"))

local EnvironmentLibrary = require("@game/ReplicatedStorage/Libraries/EnvironmentLibrary")

local Config = require("./Config")
local Types = require("./Types")
local Chop = require("@self/Chop")
local Shore = require("@self/Shore")
local Slosh = require("@self/Slosh")
local Spray = require("@self/Spray")

local Surf = {}

local Attributes = EnvironmentLibrary.Attributes

local settings: Types.SurfSettings = Config.Surf

local function merged(given: { [string]: any }): Types.SurfSettings
	local result = table.clone(Config.Surf) :: any

	for key, value in given do
		local base = result[key]

		if type(value) == "table" and type(base) == "table" then
			local nested = table.clone(base)

			for inner, innerValue in value do
				nested[inner] = innerValue
			end

			result[key] = nested
		else
			result[key] = value
		end
	end

	return result
end

local function focus(): Vector3?
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")

	if root and root:IsA("BasePart") then return root.Position end

	local camera = workspace.CurrentCamera
	return camera and camera.Focus.Position
end

local function wind(): (Vector3?, number, number)
	local heading = workspace:GetAttribute(Attributes.WindDirection)
	local speed = workspace:GetAttribute(Attributes.WindSpeed)
	local power = workspace:GetAttribute(Attributes.WindPower)

	if typeof(heading) ~= "Vector3" or heading.Magnitude < 1e-3 then return nil, 0, 0 end

	local level = Vector3.new(heading.X, 0, heading.Z)
	if level.Magnitude < 1e-3 then return nil, 0, 0 end

	return level.Unit, if type(speed) == "number" then speed else 0, if type(power) == "number" then power else 0
end

function Surf.Start(given: { [string]: any }): boolean
	settings = merged(given)
	Shore.Reset()
	Chop.Reset()
	Spray.Reset()
	Slosh.Reset()

	return true
end

function Surf.Step(deltaTime: number, level: number)
	if #Jloader.GlobalFunctions.Water.Parts() == 0 then return end

	local at = focus()
	local heading, speed, power = wind()
	if not at or not heading then return end

	Shore.Scan(at, settings)

	local detail = Jloader.GlobalFunctions.Detail.Lerp(settings.Least, 1)
	local strength = level * power * detail

	Chop.Step(deltaTime, strength, at, heading, speed, settings)
	Spray.Step(deltaTime, strength, at, heading, settings)
	Slosh.Step(deltaTime, level * power, heading, settings)
end

function Surf.Idle(): boolean
	return true
end

function Surf.Stop()
	Chop.Reset()
	Spray.Reset()
	Slosh.Reset()
	Shore.Reset()
end

return Surf
