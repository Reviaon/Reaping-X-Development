--[[@
	**EnvironmentService**: the arena in force and the time of day, shared with every client
	- **Clock** (`DayClock`): marked when an arena starts; clients work the hour out from server time, nothing ticks over the network
	- **Arena:** `SetArena` switches the lighting set and restarts the clock at the arena's `StartHour`
	- **Time of day:** written to Workspace only when the band changes; `TimeChanged` fires with it on the server
	- **SetHour / SetTime** move the clock on the spot (a forced night) and leave it running from there
	- A new arena is a module in `EnvironmentLibrary/Arenas` and a folder of presets in `Storage.Lighting`
]]
local Jloader = require("@game/ReplicatedStorage/JLoader")
local EnvironmentLibrary = require("@game/ReplicatedStorage/Libraries/EnvironmentLibrary")

local Config = require("@self/Config")

local EnvironmentService = Jloader.CreateService({ Name = script.Name })

EnvironmentService.ArenaChanged = Jloader.GlobalFunctions.Signal.new()
EnvironmentService.TimeChanged = Jloader.GlobalFunctions.Signal.new()

local DayClock = Jloader.GlobalFunctions.DayClock
local Attributes = EnvironmentLibrary.Attributes

local function refresh()
	local time = DayClock.TimeAt(DayClock.Now())
	if not time or time == workspace:GetAttribute(Attributes.Time) then return end

	workspace:SetAttribute(Attributes.Time, time)
	EnvironmentService.TimeChanged:Fire(time)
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

	DayClock.Mark(arena.StartHour, arena.DayLength)
	workspace:SetAttribute(Attributes.Arena, name)

	self.ArenaChanged:Fire(name)
	refresh()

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

function EnvironmentService:Load()
	self:SetArena(Config.StartingArena)

	while true do
		task.wait(Config.Poll)
		refresh()
	end
end

return EnvironmentService
