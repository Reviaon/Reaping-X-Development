local TweenService = game:GetService("TweenService")

local EnvironmentLibrary = require("@game/ReplicatedStorage/Libraries/EnvironmentLibrary")
local EnvironmentTypes = require("@game/ReplicatedStorage/Libraries/EnvironmentLibrary/Types")
local WindFronts = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/WindFronts")

local Config = require("../Config")
local Types = require("../Types")

local Sky = {}

local Attributes = EnvironmentLibrary.Attributes

local tween: Tween? = nil
local was: Types.Wind? = nil
local aim: Types.Wind = Config.Sky.Wind
local changed = 0

local function flat(direction: Vector3, fallback: Vector3): Vector3
	local level = Vector3.new(direction.X, 0, direction.Z)

	return if level.Magnitude > 1e-3 then level.Unit else fallback
end

local function over(base: Types.Sky, layer: EnvironmentTypes.Sky?): Types.Sky
	if not layer then return base end

	local wind = table.clone(base.Wind)

	for key, value in (layer.Wind or {}) :: any do
		(wind :: any)[key] = value
	end

	wind.Direction = flat(wind.Direction, base.Wind.Direction)

	return {
		Cover = layer.Cover or base.Cover,
		Density = layer.Density or base.Density,
		Color = layer.Color or base.Color,
		Wind = wind,
	}
end

local function blend(now: number): Types.Wind
	local from = was
	if not from then return aim end

	local t = math.clamp((now - changed) / Config.SkyFade.Time, 0, 1)
	local function mix(a: number, b: number): number
		return a + (b - a) * t
	end

	return {
		Speed = mix(from.Speed, aim.Speed),
		Power = mix(from.Power, aim.Power),
		Direction = flat(from.Direction:Lerp(aim.Direction, t), aim.Direction),
		Gust = mix(from.Gust, aim.Gust),
		Sway = mix(from.Sway, aim.Sway),
	}
end

local function clouds(): Clouds
	local found = workspace.Terrain:FindFirstChildOfClass("Clouds")
	if found then return found end

	local made = Instance.new("Clouds")
	made.Cover = 0
	made.Density = 0
	made.Parent = workspace.Terrain

	return made
end

local function blow()
	local base = blend(os.clock())
	local phase = (workspace:GetServerTimeNow() % Config.WindWrap) / Config.WindPeriod
	local seed = Config.WindSeed

	local speed = math.max(base.Speed * (1 + base.Gust * math.noise(phase, 0, seed) * 2), 0)
	local power = math.clamp(base.Power * (1 + base.Gust * math.noise(0, phase, seed) * 2), 0, 1)
	local turn = math.rad(base.Sway * math.noise(phase, seed, 0) * 2)
	local heading = CFrame.Angles(0, turn, 0) * base.Direction

	local camera = workspace.CurrentCamera
	local eye = if camera then camera.CFrame.Position else Vector3.zero

	WindFronts.Aim(base.Direction)

	local surge = WindFronts.At(eye.X, eye.Z, WindFronts.Clock())

	workspace.GlobalWind = heading * speed * (1 + surge * Config.WindSurge)
	workspace:SetAttribute(Attributes.WindSpeed, speed)
	workspace:SetAttribute(Attributes.WindPower, power)
	workspace:SetAttribute(Attributes.WindDirection, heading)
end

function Sky.Set(arena: EnvironmentTypes.Sky?, weather: EnvironmentTypes.Sky?)
	local goal = over(over(Config.Sky, arena), weather)
	local target = clouds()
	local now = os.clock()

	if tween then
		tween:Cancel()
	end

	if not target.Enabled or (target.Cover == 0 and target.Density == 0) then
		target.Enabled = true
		target.Cover, target.Density, target.Color = goal.Cover, goal.Density, goal.Color
	else
		local made = TweenService:Create(target, Config.SkyFade, { Cover = goal.Cover, Density = goal.Density, Color = goal.Color })
		made:Play()
		tween = made
	end

	was = if was then blend(now) else goal.Wind
	aim = goal.Wind
	changed = now
end

function Sky.Heading(): Vector3
	return blend(os.clock()).Direction
end

function Sky.Run()
	while true do
		blow()
		task.wait(Config.WindStep)
	end
end

return Sky
