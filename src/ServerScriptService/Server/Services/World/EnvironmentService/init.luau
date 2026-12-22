local Jloader = require("@game/ReplicatedStorage/JLoader")
local EnvironmentLibrary = require("@game/ReplicatedStorage/Libraries/EnvironmentLibrary")
local EnvironmentTypes = require("@game/ReplicatedStorage/Libraries/EnvironmentLibrary/Types")

local Config = require("@self/Config")
local Exposure = require("@self/Exposure")
local Habitat = require("@self/Habitat")
local Strikes = require("@self/Strikes")
local Grass = require("@self/Grass")
local Trample = require("@self/Trample")
local Types = require("@self/Types")
local Weather = require("@self/Weather")
local Wildlife = require("@self/Wildlife")

local EnvironmentService = Jloader.CreateService({
	Name = script.Name,
	Signals = {
		Remote = { "Struck", "WildlifeSync" },
	},
})

EnvironmentService.ArenaChanged = Jloader.GlobalFunctions.Signal.new()
EnvironmentService.TimeChanged = Jloader.GlobalFunctions.Signal.new()
EnvironmentService.WeatherChanged = Weather.Changed

local DayClock = Jloader.GlobalFunctions.DayClock
local Attributes = EnvironmentLibrary.Attributes

local function refresh()
	local time = DayClock.TimeAt(DayClock.Now())
	if not time or time == workspace:GetAttribute(Attributes.Time) then return end

	workspace:SetAttribute(Attributes.Time, time)
	EnvironmentService.TimeChanged:Fire(time)
end

function EnvironmentService:Arenas(): { string }
	return EnvironmentLibrary.Arenas()
end

function EnvironmentService:ArenaOf(name: string): EnvironmentTypes.Arena?
	return EnvironmentLibrary.Arena(name)
end

function EnvironmentService:Arena(): string?
	return workspace:GetAttribute(Attributes.Arena)
end

function EnvironmentService:Time(): string?
	return workspace:GetAttribute(Attributes.Time)
end

function EnvironmentService:Hour(): number?
	return DayClock.Now()
end

function EnvironmentService:SetArena(name: string): boolean
	local arena = EnvironmentLibrary.Arena(name)

	if not arena then
		warn(`[EnvironmentService] No arena "{name}" in EnvironmentLibrary.Arenas`)
		return false
	end

	local MapService = Jloader.GetService("MapService")
	local kept = self:Arena() == name and arena.Map ~= nil and MapService:Has(arena.Map)

	if arena.Map and not MapService:Build(arena.Map) then
		return false
	end

	if kept then return true end

	DayClock.Mark(arena.StartHour, arena.DayLength)
	workspace:SetAttribute(Attributes.Arena, name)

	self.ArenaChanged:Fire(name)
	refresh()
	Weather.Start(arena)

	return true
end

function EnvironmentService:SetHour(hour: number)
	DayClock.Mark(hour)
	refresh()
end

function EnvironmentService:SetTime(name: string): boolean
	local hour = DayClock.Midpoint(name)
	if not hour then return false end

	self:SetHour(hour)

	return true
end

function EnvironmentService:Weathers(): { string }
	return EnvironmentLibrary.Weathers()
end

function EnvironmentService:Weather(): string?
	return Weather.Current()
end

function EnvironmentService:SetWeather(name: string, duration: number?): boolean
	return Weather.Set(name, duration)
end

function EnvironmentService:ClearWeather()
	Weather.Clear()
end

function EnvironmentService:Strike(around: Vector3?): boolean
	return Strikes.Strike(function(position: Vector3, normal: Vector3, water: boolean)
		self.Struck:FireAll(position, normal, water)
	end, around)
end

function EnvironmentService:InHabitat(point: Vector3): boolean
	return Habitat.Inside(point)
end

function EnvironmentService:ZoneOf(point: Vector3): string?
	return Habitat.ZoneOf(point)
end

function EnvironmentService:GrassCovering(point: Vector3, share: number, height: number): number
	Grass.Watch()
	return Grass.Covering(point, share, height)
end

function EnvironmentService:Plants(point: Vector3, reach: number, visit: (Types.Plant) -> ())
	Grass.Plants(point, reach, visit)
end

function EnvironmentService:Rain(point: Vector3): number
	local entry = Weather.Entry()
	if not entry or not entry.Douses or Exposure.Covered(point) then return 0 end

	return entry.Douses
end

function EnvironmentService:InStartArea(point: Vector3): boolean
	return Habitat.StartArea(point)
end

function EnvironmentService:Wildlife(): { string }
	return Wildlife.Active()
end

function EnvironmentService:Swarm(player: Player?, kind: string?): boolean
	return Wildlife.Swarm(kind, player)
end

function EnvironmentService:Load()
	Weather.Validate()
	task.spawn(Exposure.Run)
	task.spawn(Trample.Run)
	Wildlife.Run(self.WildlifeSync)
	workspace:GetAttributeChangedSignal(Config.MapLoaded):Connect(function()
		task.defer(Habitat.Warm)
	end)
	task.spawn(Weather.Run, Config.WeatherPoll)
	task.spawn(Strikes.Run, function(position: Vector3, normal: Vector3, water: boolean)
		self.Struck:FireAll(position, normal, water)
	end)

	if Config.StartingArena then
		self:SetArena(Config.StartingArena)
	end

	while true do
		task.wait(Config.Poll)
		refresh()
	end
end

return EnvironmentService
