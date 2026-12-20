--!native
local NoiseTable = require("./NoiseTable")
local Types = require("../Types")

local sample = NoiseTable.Sample
local TAU = 2 * math.pi

local WaveField = {}
WaveField.__index = WaveField

function WaveField.new(settings: Types.Settings): Types.Field
	local self = setmetatable({}, WaveField)
	local period = settings.TileSize
	local causticRepeats = math.max(1, math.round(period / settings.CausticScale))
	local causticSpan = period / causticRepeats
	local swell = math.rad(settings.WaveDirection)
	local detail = swell + math.rad(70)
	local flow = math.rad(settings.CausticDirection)

	self.Noise = NoiseTable.Get(settings.Seed, settings.NoiseSize, settings.NoisePeriod, settings.NoiseOctaves)
	self.NoiseSize = settings.NoiseSize
	self.Period = period
	self.Base = {
		Height = settings.WaveHeight,
		Detail = settings.WaveDetail,
		Crest = settings.SwellHeight,
		Sharpness = math.max(1, settings.SwellSharpness),
	}
	self.StormHeight = math.max(1, settings.StormHeight)
	self.StormSwell = math.max(1, settings.StormSwell)
	self.StormDetail = math.max(0, settings.StormDetail)
	self.StormSharpness = math.max(0, settings.StormSharpness)
	self.StormSpeed = math.max(1, settings.StormSpeed)
	self.SwellX, self.SwellZ = math.cos(swell), math.sin(swell)
	self.DetailX, self.DetailZ = math.cos(detail), math.sin(detail)
	self.SwellSpeed = settings.WaveSpeed / period

	local cycles = period / math.max(1, settings.SwellLength)
	local kx, kz = math.round(cycles * math.cos(swell)), math.round(cycles * math.sin(swell))
	if kx == 0 and kz == 0 then
		kx = 1
	end
	self.CrestKX, self.CrestKZ = TAU * kx, TAU * kz
	self.CrestRate = TAU * settings.WaveSpeed * math.sqrt(kx * kx + kz * kz) / period
	local crossAngle = swell + math.rad(settings.SwellCrossAngle)
	local crossCycles = cycles / 0.78
	local cx, cz = math.round(crossCycles * math.cos(crossAngle)), math.round(crossCycles * math.sin(crossAngle))
	if cx == 0 and cz == 0 then
		cz = 1
	end
	self.Cross = math.max(0, settings.SwellCross)
	self.CrossKX, self.CrossKZ = TAU * cx, TAU * cz
	self.CrossRate = TAU * settings.WaveSpeed * 0.88 * math.sqrt(cx * cx + cz * cz) / period
	self.Variation = math.max(0, settings.SwellVariation) * 1.7
	self.GroupSpeed = 0.5 * settings.WaveSpeed / period
	self.CrestCurve = table.create(258, 0)
	self.Storm = -1
	self:SetStorm(0)

	local shadeRepeats = math.max(1, math.round(period / (settings.NoisePeriod * math.max(1, settings.ShadeScale))))
	self.ShadeFrequency = shadeRepeats / period
	self.ShadeRate = settings.ShadeSpeed * self.ShadeFrequency
	local dark, light = settings.ShadeDark, settings.ShadeLight
	self.Shades = table.create(129)
	for i = 0, 128 do
		local q = i / 128
		self.Shades[i + 1] = dark:Lerp(light, q * q * (3 - 2 * q))
	end
	self.CausticRepeats = causticRepeats
	self.FlowU = math.cos(flow) * settings.CausticSpeed / causticSpan
	self.FlowV = math.sin(flow) * settings.CausticSpeed / causticSpan
	self.Warp = settings.CausticWarp
	self.WarpScale = math.max(1, math.round(settings.CausticWarpScale))
	self.WarpSpeed = settings.CausticWarpSpeed / period
	self.WarpRate = math.max(1, settings.WarpRate)
	return (self :: any) :: Types.Field
end

function WaveField:SetStorm(amount: number)
	local storm = math.clamp(amount, 0, 1)
	if math.abs(storm - self.Storm) < 0.002 then
		return
	end
	self.Storm = storm
	local base = self.Base
	self.Height = base.Height * (1 + (self.StormHeight - 1) * storm)
	self.Detail = base.Detail + self.StormDetail * storm
	self.Crest = base.Crest * (1 + (self.StormSwell - 1) * storm)
	self.CrestSharpness = base.Sharpness + self.StormSharpness * storm
	self.Pace = 1 + (self.StormSpeed - 1) * storm
	local curve, crest, sharpness = self.CrestCurve, self.Crest, self.CrestSharpness
	for i = 0, 257 do
		curve[i + 1] = (2 * math.min(1, i / 256) ^ sharpness - 1) * crest
	end
end

function WaveField:ShadeAt(x: number, z: number, t: number): Color3
	local u, v = x * self.ShadeFrequency, z * self.ShadeFrequency
	local drift = (t * self.ShadeRate) % 100
	local a = sample(self.Noise, self.NoiseSize, u - drift * 0.86 + 0.3, v + drift * 0.51 + 0.19)
	local b = sample(self.Noise, self.NoiseSize, v * 2 - drift * 0.66 + 0.7, u * 2 + drift * 0.93)
	return self.Shades[math.clamp(math.round(74 + 135 * a + 57 * b), 0, 128) + 1]
end

function WaveField:Phases(t: number): (number, number)
	return (t * self.CrestRate) % TAU, (t * self.CrossRate) % TAU
end

function WaveField:Envelope(u: number, v: number, t: number): number
	local g = (t * 10) // 1 / 10 * self.GroupSpeed
	local n = sample(self.Noise, self.NoiseSize, v - self.SwellZ * g + 0.23, u - self.SwellX * g + 0.61)
	return math.clamp(1 + self.Variation * n, 0.1, 2)
end

function WaveField:CrestAt(u: number, v: number, t: number): number
	local phase, crossPhase = self:Phases(t)
	local a = math.sin(self.CrestKX * u + self.CrestKZ * v - phase)
	local b = math.sin(self.CrossKX * u + self.CrossKZ * v - crossPhase)
	local x = ((a + self.Cross * b) / (1 + self.Cross) + 1) * 128
	local at = x // 1
	local low = self.CrestCurve[at + 1]
	return (low + (self.CrestCurve[at + 2] - low) * (x - at)) * self:Envelope(u, v, t)
end

function WaveField:HeightAt(x: number, z: number, t: number): number
	local noise, size = self.Noise, self.NoiseSize
	local u, v = x / self.Period, z / self.Period
	local s = t * self.SwellSpeed
	local swell = sample(noise, size, u + self.SwellX * s, v + self.SwellZ * s)
	local d = s * 1.35
	local detail = sample(noise, size, u * 2 + self.DetailX * d + 0.37, v * 2 + self.DetailZ * d + 0.11)
	local height = (swell + detail * self.Detail) * self.Height
	if self.Crest > 0 then
		height += self:CrestAt(u, v, t)
	end
	return height
end

function WaveField:CausticUV(x: number, z: number, t: number): (number, number)
	local noise, size = self.Noise, self.NoiseSize
	local u, v = x / self.Period, z / self.Period
	local s = (t * self.WarpSpeed) % 1
	local k = self.WarpScale
	local wu = sample(noise, size, u * k + s + 0.31, v * k + 0.57)
	local wv = sample(noise, size, u * k + 0.73, v * k - s + 0.19)
	local repeats = self.CausticRepeats
	return u * repeats + wu * self.Warp, v * repeats + wv * self.Warp
end

function WaveField:FlowOffset(t: number): (number, number)
	return (t * self.FlowU) % 1, (t * self.FlowV) % 1
end

function WaveField:MaxHeight(): number
	local base = self.Base
	return base.Height * self.StormHeight * (1 + base.Detail + self.StormDetail) + base.Crest * self.StormSwell * 2
end

return WaveField
