local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Jloader = require(ReplicatedStorage:WaitForChild("JLoader"))

local Types = require("../Types")

local Bolts = {}

type Lit = {
	Bolt: any,
	Settings: Types.LightningSettings,
	Struck: number,
	Until: number,
	Fading: number?,
	Thickness: number,
	Radius: number,
	Inner: number,
	Seed: number,
}

local FADE = 0.2

local lit: { Lit } = {}
local rng = Random.new()

local function heading(): Vector3
	local angle = rng:NextNumber(0, math.pi * 2)

	return Vector3.new(math.cos(angle), 0, math.sin(angle))
end

local function stutter(entry: Lit, since: number): number
	local settings = entry.Settings
	if settings.Flicker <= 0 then return 0 end

	return math.clamp(0.5 - math.noise(since * settings.Flicker, entry.Seed, 0) * 2.2, 0, 1)
end

function Bolts.Parts(settings: Types.LightningSettings): number
	return settings.Segments + settings.Branches * math.max(math.floor(settings.Segments * 0.4), 4)
end

function Bolts.Strike(at: Vector3, settings: Types.LightningSettings): Vector3
	local LightningBolt = Jloader.GlobalFunctions.LightningBolt
	local height = settings.Height
	local bow = settings.Bow * height
	local wander = settings.Wander * height
	local lean = settings.Lean * height
	local drift = heading() * rng:NextNumber(lean * 0.35, lean)

	local sky = at + Vector3.new(drift.X, height, drift.Z)
	local top = { WorldPosition = sky, WorldAxis = heading() }
	local bottom = { WorldPosition = at, WorldAxis = heading() }
	local segments = Jloader.GlobalFunctions.Detail.Count(settings.Segments, settings.Least, 8)

	local speed = 1 / math.max(settings.Strike, 0.02)
	local length = FADE + speed * (settings.Hold + settings.Dissipate + 1)
	local struck = os.clock() + (1 + FADE) / speed

	local function dress(bolt: any, thickness: number, inner: number, outer: number, curve: number)
		bolt.Curve0, bolt.Curve1 = curve, curve
		bolt.PulseSpeed, bolt.FadeLength, bolt.PulseLength = speed, FADE, length
		bolt.ContractFrom = 2
		bolt.AnimationSpeed = settings.Writhe
		bolt.Frequency = settings.Jaggedness
		bolt.MinRadius, bolt.MaxRadius = inner, outer
		bolt.MinThickness, bolt.MaxThickness = 0.15, 1.35
		bolt.Thickness = thickness
		bolt.Color = settings.Color

		table.insert(lit, {
			Bolt = bolt,
			Settings = settings,
			Struck = struck,
			Until = struck + settings.Hold,
			Fading = nil,
			Thickness = thickness,
			Radius = outer,
			Inner = inner,
			Seed = rng:NextNumber(0, 500),
		})
	end

	local stroke = LightningBolt.new(top, bottom, segments)
	dress(stroke, settings.Thickness, wander * 0.15, wander, bow)

	local p1 = sky + top.WorldAxis * bow
	local p2 = at - bottom.WorldAxis * bow
	local veer = math.rad(math.clamp(settings.BranchSpread, 0, 85))
	local forkSegments = math.max(math.floor(segments * 0.4), 4)

	for _ = 1, settings.Branches do
		local share = rng:NextNumber(0.2, 0.8)
		local from = LightningBolt.Curve(share, sky, p1, p2, at)
		local drop = math.max((from.Y - at.Y) * settings.BranchLength, 1)
		local out = math.tan(rng:NextNumber(veer * 0.35, veer)) * drop
		local way = heading()
		local to = from + Vector3.new(way.X * out, -drop, way.Z * out)

		local fork = LightningBolt.new({ WorldPosition = from, WorldAxis = heading() }, { WorldPosition = to, WorldAxis = heading() }, forkSegments)
		dress(fork, settings.Thickness * settings.BranchThickness, wander * 0.1, wander * 0.7, bow * 0.4)
		fork.Started = stroke.Started + share / speed
	end

	return sky
end

function Bolts.Step(now: number)
	for index = #lit, 1, -1 do
		local entry = lit[index]
		local bolt = entry.Bolt
		local settings = entry.Settings

		if bolt._Destroyed then
			table.remove(lit, index)
		elseif now >= entry.Until then
			entry.Fading = entry.Fading or now

			local through = math.min((now - (entry.Fading :: number)) / math.max(settings.Dissipate, 1e-3), 1)
			local dip = settings.FlickerDepth * stutter(entry, now - entry.Struck) * (1 - through)

			bolt.Thickness = entry.Thickness * (1 - through)
			bolt.MaxRadius = entry.Radius * (1 + settings.Spread * through)
			bolt.MinRadius = entry.Inner * (1 + settings.Spread * through)
			bolt.MinTransparency = math.min(through + dip, 1)

			if through >= 1 then
				bolt:Destroy()
				table.remove(lit, index)
			end
		elseif now >= entry.Struck then
			local since = now - entry.Struck
			local through = since / math.max(entry.Until - entry.Struck, 1e-3)
			local wave = if settings.Pulses > 0 then (1 - math.cos(through * settings.Pulses * 2 * math.pi)) / 2 else 0
			local dim = settings.PulseDepth * wave + settings.FlickerDepth * stutter(entry, since)

			bolt.MinTransparency = math.min(dim, 0.8)
			bolt.Thickness = entry.Thickness * (1 - 0.35 * wave)
		end
	end
end

function Bolts.Idle(): boolean
	return #lit == 0
end

function Bolts.Clear()
	for _, entry in lit do
		entry.Bolt:Destroy()
	end

	table.clear(lit)
end

return Bolts
