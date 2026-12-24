local Lighting = game:GetService("Lighting")

local DayClock = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/DayClock")
local Fire = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Fire")
local Flames = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Effects/Flames")

local Config = require("./Config")

local Signals = {}

local shown: { [Instance]: Flames.Flame } = {}
local night: number? = nil

local function isNight(): boolean
	return DayClock.TimeAt(DayClock.Now() or Lighting.ClockTime) == "Night"
end

local function dusk(elapsed: number): number
	local goal = if isNight() then 1 else 0
	local at = night or goal
	local step = elapsed / Config.Signals.Dusk

	night = at + math.clamp(goal - at, -step, step)

	return night :: number
end

local function nearest(eye: Vector3): { [Instance]: number }
	local far: { [Instance]: number } = {}
	local found: { Instance } = {}

	for _, source in Fire.Sources() do
		if Fire.Signal(source) then
			far[source] = (Fire.Middle(source) - eye).Magnitude
			table.insert(found, source)
		end
	end

	table.sort(found, function(a, b)
		return far[a] < far[b]
	end)

	local chosen: { [Instance]: number } = {}

	for index = 1, math.min(#found, Config.Signals.Most) do
		chosen[found[index]] = far[found[index]]
	end

	return chosen
end

local function open(source: Instance): Flames.Flame?
	local look = Fire.Signal(source)
	if not look then return nil end

	return Flames.Take(look, workspace.Terrain, CFrame.new(Fire.Middle(source) + Vector3.yAxis * Config.Signals.Lift))
end

local function glow(distance: number): number
	local settings = Config.Signals
	local through = math.clamp((distance - settings.Clear) / (settings.Far - settings.Clear), 0, 1)

	return math.round(settings.Glow ^ through * 10) / 10
end

local function step(elapsed: number)
	local settings = Config.Signals
	local chosen = nearest(workspace.CurrentCamera.CFrame.Position)
	local clock, dark = workspace:GetServerTimeNow(), dusk(elapsed)

	for source, flame in shown do
		if not chosen[source] then
			shown[source] = nil
			Flames.Drop(flame)
		end
	end

	for source, distance in chosen do
		local flame = shown[source] or open(source)
		if not flame then continue end

		shown[source] = flame

		local left = math.clamp(Fire.Left(source, clock) / settings.Last, 0, 1)
		local wide = math.clamp(distance / settings.Near, 1, settings.Widest)

		Flames.Strength(flame, settings.Least + (1 - settings.Least) * left)
		Flames.Spread(flame, math.round(wide * 20) / 20)
		Flames.Shade(flame, dark, glow(distance))
	end
end

function Signals.Run()
	local elapsed = Config.Signals.Poll

	while true do
		step(elapsed)
		elapsed = task.wait(Config.Signals.Poll)
	end
end

return Signals
