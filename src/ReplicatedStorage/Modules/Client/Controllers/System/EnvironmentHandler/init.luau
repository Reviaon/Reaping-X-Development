local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Jloader = require(ReplicatedStorage:WaitForChild("JLoader"))
local EnvironmentHandler = Jloader.CreateHandler({ Name = script.Name })

EnvironmentHandler.ZoneChanged = Jloader.GlobalFunctions.Signal.new()

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local EnvironmentLibrary = require("@game/ReplicatedStorage/Libraries/EnvironmentLibrary")

local Ambience = require("@self/Atmosphere/Ambience")
local Config = require("@self/Config")
local Presets = require("@self/Atmosphere/Presets")
local Sky = require("@self/Atmosphere/Sky")
local Sway = require("@self/Foliage/Sway")
local Grass = require("@self/Foliage/Grass")
local Swarm = require("@self/Creatures/Swarm")
local Visuals = require("@self/Atmosphere/Visuals")
local Wildlife = require("@self/Creatures/Wildlife")
local Wind = require("@self/Wind")
local Zones = require("@self/Atmosphere/Zones")

local DayClock = Jloader.GlobalFunctions.DayClock
local Attributes = EnvironmentLibrary.Attributes
local At = EnvironmentLibrary.At

local zone: string? = nil
local queued = false
local overlays: { [string]: string? } = {}
local lastOverlays: { [string]: string? } = {}
local overlayFade: number? = nil

local function applyOverlays(sets: { string })
	local keys = {}

	for key in overlays do
		table.insert(keys, key)
	end

	table.sort(keys)

	for _, key in keys do
		local overlay = EnvironmentLibrary.Overlay(overlays[key])

		if overlay and overlay.Lighting then
			table.insert(sets, overlay.Lighting)
		end
	end

	local Sounds = Jloader.GlobalFunctions.SoundService

	for key, name in lastOverlays do
		if overlays[key] ~= name then
			local overlay = EnvironmentLibrary.Overlay(name)
			local out = if overlay then overlay.SoundOut else nil

			Ambience.Set(`Overlay:{key}`, nil, nil, out)
			Sounds:Muffle(`Overlay:{key}`, false, out)
		end
	end

	for key, name in overlays do
		local overlay = EnvironmentLibrary.Overlay(name)
		if not overlay then continue end

		Ambience.Set(`Overlay:{key}`, overlay.Sounds, overlay.SoundIn, overlay.SoundOut)
		Sounds:Muffle(`Overlay:{key}`, overlay.Muffle == true, overlay.SoundIn)
	end

	lastOverlays = table.clone(overlays)
end

local function apply()
	queued = false

	local arena = EnvironmentLibrary.Arena(workspace:GetAttribute(Attributes.Arena))
	local time = workspace:GetAttribute(Attributes.Time)

	if not arena or type(time) ~= "string" then
		Swarm.Set({}, false)
		return
	end

	local here = EnvironmentLibrary.Zone(zone)
	local weather = EnvironmentLibrary.Weather(workspace:GetAttribute(Attributes.Weather))
	local sets = { arena.Lighting }

	if weather and weather.Lighting then
		table.insert(sets, weather.Lighting)
	end

	if here and here.Lighting then
		table.insert(sets, here.Lighting)
	end

	applyOverlays(sets)

	local sounds = if here and here.Sounds ~= nil then here.Sounds else arena.Sounds
	local visuals = if here and here.Visuals ~= nil then here.Visuals else arena.Visuals
	local swarms = if here and here.Swarms ~= nil then here.Swarms else arena.Swarms
	local over = overlayFade
	overlayFade = nil

	Presets.Apply(sets, time, over)
	Sky.Set(arena.Sky, if weather then weather.Sky else nil)
	Ambience.Set("Arena", At(sounds, time))
	local rain = if weather then At(weather.Sounds, time) else nil

	Ambience.Set("Weather", rain)
	Ambience.Duck(if rain and weather then weather.Duck or Config.Duck else 1)
	local shown = table.clone(At(visuals, time) or {})

	for _, name in if weather then At(weather.Visuals, time) or {} else {} do
		table.insert(shown, name)
	end

	Visuals.Set(shown)
	Swarm.Set(At(swarms, time) or {}, weather ~= nil)
end

local function queue()
	if queued then return end

	queued = true
	task.defer(apply)
end

local function position(): Vector3?
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")

	if root and root:IsA("BasePart") then
		return root.Position
	end

	local camera = workspace.CurrentCamera

	return camera and camera.CFrame.Position
end

function EnvironmentHandler:Swarms(): { string }
	return Swarm.Active()
end

function EnvironmentHandler:Wildlife(): { string }
	return Wildlife.Active()
end

function EnvironmentHandler:Wind(): { [string]: number }
	return Wind.Counts()
end

function EnvironmentHandler:Zone(): string?
	return zone
end

function EnvironmentHandler:Overlay(key: string, name: string?)
	if overlays[key] == name then return end

	local overlay = EnvironmentLibrary.Overlay(name or overlays[key])

	overlays[key] = name
	overlayFade = if overlay then overlay.Fade else nil
	queue()
end

function EnvironmentHandler:Load()
	Wildlife.Start()

	workspace:GetAttributeChangedSignal(Attributes.Arena):Connect(queue)
	workspace:GetAttributeChangedSignal(Attributes.Time):Connect(queue)
	workspace:GetAttributeChangedSignal(Attributes.Weather):Connect(queue)

	RunService.RenderStepped:Connect(function()
		local hour = DayClock.Now()
		local camera = workspace.CurrentCamera

		if hour then
			Lighting.ClockTime = hour
		end

		if camera then
			Visuals.Follow(CFrame.new(camera.CFrame.Position))
		end
	end)

	Zones.Follow()
	task.spawn(Sky.Run)
	Sway.Run()
	Grass.Run()
	Wind.Run()
	queue()

	while true do
		local at = position()
		local now = if at then Zones.At(at) else nil

		if now ~= zone then
			zone = now
			self.ZoneChanged:Fire(now)
			queue()
		end

		task.wait(Config.ZonePoll)
	end
end

return EnvironmentHandler
