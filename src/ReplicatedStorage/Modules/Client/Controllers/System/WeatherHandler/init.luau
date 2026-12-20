local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Jloader = require(ReplicatedStorage:WaitForChild("JLoader"))
local WeatherHandler = Jloader.CreateHandler({ Name = script.Name })

local RunService = game:GetService("RunService")

local EnvironmentLibrary = require("@game/ReplicatedStorage/Libraries/EnvironmentLibrary")

local Bodies = require("@self/Bodies")
local Config = require("@self/Config")
local Lightning = require("@self/Lightning")
local Rain = require("@self/Rain")
local Surf = require("@self/Surf")
local Swell = require("@self/Swell")
local Types = require("@self/Types")

local Attributes = EnvironmentLibrary.Attributes

local effects: { [string]: Types.Effect } = { Rain = Rain, Lightning = Lightning, Surf = Surf, Swell = Swell }
local running: { [string]: Types.Running } = {}

local function same(a: { [string]: any }, b: { [string]: any }): boolean
	for key, value in a do
		if b[key] ~= value then return false end
	end

	for key in b do
		if a[key] == nil then return false end
	end

	return true
end

local function refresh()
	local weather = EnvironmentLibrary.Weather(workspace:GetAttribute(Attributes.Weather))
	local wanted = if weather and weather.Effects then weather.Effects else {}

	for name, entry in running do
		entry.Wanted = wanted[name] ~= nil and same(wanted[name], entry.Settings)
	end

	for name, settings in wanted do
		local effect = effects[name]

		if not effect then
			warn(`[WeatherHandler] No effect "{name}"`)
		elseif not running[name] and effect.Start(settings) then
			running[name] = { Effect = effect, Settings = settings, Level = 0, Wanted = true }
		end
	end
end

local function target(): number
	local finish = workspace:GetAttribute(Attributes.WeatherEnd)
	if type(finish) ~= "number" then return 1 end

	return math.clamp((finish - workspace:GetServerTimeNow()) / Config.Ramp, 0, 1)
end

local function step(deltaTime: number)
	local goal = target()

	debug.profilebegin("WeatherHandler")

	for name, entry in running do
		local aim = if entry.Wanted then goal else 0
		local change = deltaTime / Config.Ramp

		entry.Level = math.clamp(entry.Level + math.clamp(aim - entry.Level, -change, change), 0, 1)
		debug.profilebegin(name)
		entry.Effect.Step(deltaTime, entry.Level)
		debug.profileend()

		if not entry.Wanted and entry.Level <= 0 and entry.Effect.Idle() then
			entry.Effect.Stop()
			running[name] = nil
			refresh()
		end
	end

	debug.profileend()
end

function WeatherHandler:Load()
	workspace:GetAttributeChangedSignal(Attributes.Weather):Connect(refresh)
	RunService.RenderStepped:Connect(step)

	refresh()
	Bodies.Run()
end

return WeatherHandler
