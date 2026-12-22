local Fire = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Fire")

local Air = require("./Air")
local Config = require("./Config")
local Types = require("./Types")

local Hearths = {}

local known: { [Instance]: Types.Hearth } = {}

local function fuelOf(source: Instance): number?
	local fuel = source:GetAttribute(Fire.Config.Fuel)
	return if typeof(fuel) == "number" then fuel else nil
end

local function feed(source: Instance)
	local fuel = fuelOf(source)
	if not fuel then return end

	local clock = workspace:GetServerTimeNow()
	source:SetAttribute(Fire.Config.Began, clock)
	source:SetAttribute(Fire.Config.Ends, clock + fuel)
end

local function meet(source: Instance): Types.Hearth
	local hearth = known[source]
	if hearth then return hearth end

	local made: Types.Hearth = { Soaked = 0, Quiet = {} }
	known[source] = made

	if not Fire.IsOut(source) then
		feed(source)
	end

	return made
end

local function hush(source: Instance, hearth: Types.Hearth)
	for _, item in source:GetDescendants() do
		if (item:IsA("ParticleEmitter") or item:IsA("Light") or item:IsA("Fire") or item:IsA("Smoke")) and item.Enabled then
			item.Enabled = false
			table.insert(hearth.Quiet, item)
		end
	end
end

local function quench(source: Instance, reason: string)
	if Fire.IsOut(source) then return end

	local hearth = meet(source)

	if fuelOf(source) then
		source:SetAttribute(Fire.Config.Fuel, math.max(Fire.Left(source, workspace:GetServerTimeNow()), 0))
	end

	hearth.Soaked = 0
	hearth.Calm = nil
	source:SetAttribute(Fire.Config.Ends, nil)
	source:SetAttribute(Fire.Config.Out, reason)
	hush(source, hearth)
end

function Hearths.Relight(source: Instance): boolean
	if not Fire.Relights(source) or not Air.Still(Fire.Middle(source)) then return false end

	local hearth = meet(source)

	for _, item in hearth.Quiet do
		(item :: any).Enabled = true
	end

	table.clear(hearth.Quiet)
	source:SetAttribute(Fire.Config.Out, nil)
	feed(source)

	return true
end

function Hearths.Step()
	local clock = workspace:GetServerTimeNow()

	for _, source in Fire.Sources() do
		if Fire.Kind(source) then continue end

		meet(source)

		if Fire.Left(source, clock) <= 0 then
			quench(source, "Spent")
		end
	end
end

local function calm(source: Instance, hearth: Types.Hearth, now: number)
	if fuelOf(source) then return end

	if not Air.Still(Fire.Middle(source)) then
		hearth.Calm = nil
		return
	end

	local since = hearth.Calm or now
	hearth.Calm = since

	if now - since >= Config.Weather.Calm then
		Hearths.Relight(source)
	end
end

function Hearths.Weather(delta: number, now: number)
	for source, hearth in known do
		if not source:IsDescendantOf(workspace) then
			known[source] = nil
			continue
		end

		if Fire.IsOut(source) then
			calm(source, hearth, now)
			continue
		end

		local air = Air.At(Fire.Middle(source))
		hearth.Soaked = if air.Rain > 0 then hearth.Soaked + air.Rain * delta else 0

		if Air.Blows(air) then
			quench(source, "Wind")
		elseif hearth.Soaked >= 1 then
			quench(source, "Rain")
		end
	end
end

return Hearths
