local EnvironmentLibrary = require("@game/ReplicatedStorage/Libraries/EnvironmentLibrary")

local Attributes = EnvironmentLibrary.Attributes
local Times = EnvironmentLibrary.Times

local DayClock = {}

local bands: { { Name: string, From: number, To: number, Order: number } } = {}

for name, time in Times do
	table.insert(bands, { Name = name, From = time.From % 24, To = time.To % 24, Order = time.Order })
end

table.sort(bands, function(a, b)
	return if a.Order == b.Order then a.Name < b.Name else a.Order < b.Order
end)

function DayClock.Within(hour: number, from: number, to: number): boolean
	hour, from, to = hour % 24, from % 24, to % 24

	if from == to then return true end
	if from < to then return hour >= from and hour < to end

	return hour >= from or hour < to
end

function DayClock.Now(): number?
	local epoch = workspace:GetAttribute(Attributes.Epoch)
	local length = workspace:GetAttribute(Attributes.Length)
	if type(epoch) ~= "number" or type(length) ~= "number" or length <= 0 then return nil end

	return ((workspace:GetServerTimeNow() - epoch) / length * 24) % 24
end

function DayClock.TimeAt(hour: number?): string?
	if not hour then return nil end

	for _, band in bands do
		if DayClock.Within(hour, band.From, band.To) then
			return band.Name
		end
	end

	return nil
end

function DayClock.Midpoint(name: string): number?
	local time = Times[name]
	if not time then return nil end

	local to = if time.To <= time.From then time.To + 24 else time.To

	return ((time.From + to) / 2) % 24
end

function DayClock.Mark(hour: number, length: number?)
	local current = workspace:GetAttribute(Attributes.Length)
	local seconds = length or (if type(current) == "number" then current else nil)
	assert(seconds and seconds > 0, "DayClock.Mark needs a day length before its first mark")

	workspace:SetAttribute(Attributes.Length, seconds)
	workspace:SetAttribute(Attributes.Epoch, workspace:GetServerTimeNow() - (hour % 24) / 24 * seconds)
end

return DayClock
