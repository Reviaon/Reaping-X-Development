local Place = require("./Place")
local Pool = require("./Pool")
local Types = require("../../Types")

local Step = {}

local function approach(current: number, target: number, rate: number, delta: number): number
	return current + (target - current) * (1 - math.exp(-rate * delta))
end

local function glow(flock: Types.Flock, fly: Types.Fly, record: Types.FlyRecord, alpha: number, delta: number): number
	local def = flock.Def

	if fly.Glow then
		local progress = fly.Glow + delta / math.max(def.EmitTime, 0.05)
		fly.Glow = if progress >= 1 then nil else progress
	else
		fly.EmitIn -= delta

		if fly.EmitIn <= 0 then
			fly.EmitIn = Place.Between(flock.Rng, def.EmitInterval)
			fly.Glow = 0
		end
	end

	local swell = if fly.Glow then math.sin(fly.Glow * math.pi) else 0
	local lit = swell * alpha

	for _, entry in record.Lights do
		entry.Light.Range = def.EmitRange * lit
		entry.Light.Brightness = entry.Brightness + (def.EmitBrightness - entry.Brightness) * lit
	end

	return swell
end

local function scatter(def: any, fly: Types.Fly, resting: Vector3, scatterers: { Vector3 }, delta: number)
	local want: Vector3? = nil
	local strongest = 0

	for _, at in scatterers do
		local off = Vector3.new(resting.X - at.X, 0, resting.Z - at.Z)
		local reach = off.Magnitude

		if reach < def.ScatterDistance and reach > 1e-3 then
			local strength = 1 - reach / def.ScatterDistance

			if strength > strongest then
				strongest = strength
				want = off.Unit * (def.ScatterStrength * strength)
			end
		end
	end

	if want then
		fly.Push = fly.Push:Lerp(want, 1 - math.exp(-def.ScatterSpeed * delta))
	else
		fly.Push = fly.Push:Lerp(Vector3.zero, 1 - math.exp(-delta / math.max(def.ScatterReturn, 0.01)))
	end
end

local function show(flock: Types.Flock, fly: Types.Fly, record: Types.FlyRecord, at: Vector3, alpha: number, swell: number, parts: { BasePart }, frames: { CFrame })
	local solid = record.Transparency * (1 - swell)

	fly.Part.Transparency = 1 - (1 - solid) * alpha
	Pool.Fade(flock, record, alpha, swell)
	table.insert(parts, fly.Part)
	table.insert(frames, CFrame.new(at))
end

function Step.Run(flock: Types.Flock, delta: number, origin: Vector3, scatterers: { Vector3 }, wanted: number, crossing: number, parts: { BasePart }, frames: { CFrame }): boolean
	local def = flock.Def
	local clock = os.clock()
	local phase = clock * def.FloatSpeed
	local fade = 3 / math.max(def.FadeTime, 0.05)

	for index = #flock.Bunches, 1, -1 do
		local bunch = flock.Bunches[index]
		local away = Vector3.new(bunch.Center.X - origin.X, 0, bunch.Center.Z - origin.Z).Magnitude

		if not bunch.Leaving and (away > def.RecallDistance or not flock.Running) then
			bunch.Leaving = true
		end

		bunch.Alpha = approach(bunch.Alpha, if bunch.Leaving then 0 else 1, fade, delta)

		if bunch.Leaving and bunch.Alpha <= 0.01 then
			for _, fly in bunch.Flies do
				Pool.Release(flock, fly.Part)
			end

			table.remove(flock.Bunches, index)
			continue
		end

		for _, fly in bunch.Flies do
			local record = flock.Records[fly.Part]
			if not record then continue end

			local wander = Vector3.new(
				math.noise(phase, fly.Seed, 0),
				math.noise(0, phase, fly.Seed) * 0.6,
				math.noise(fly.Seed, 0, phase)
			) * (def.FloatRadius * 2)
			local resting = fly.Anchor + wander

			scatter(def, fly, resting, scatterers, delta)

			local swell = glow(flock, fly, record, bunch.Alpha, delta)
			show(flock, fly, record, resting + fly.Push, bunch.Alpha, swell, parts, frames)
		end
	end

	local travelFade = math.max(def.TravelFade, 0.05)

	for index = #flock.Travellers, 1, -1 do
		local traveller = flock.Travellers[index]
		local record = flock.Records[traveller.Part]

		traveller.Age += delta

		local left = traveller.Life - traveller.Age
		local target = math.min(traveller.Age / travelFade, left / travelFade, 1)
		local far = Vector3.new(traveller.At.X - origin.X, 0, traveller.At.Z - origin.Z).Magnitude

		if far > def.RecallDistance or not flock.Running then
			target = math.min(target, approach(traveller.Alpha, 0, 3 / travelFade, delta))
		end

		traveller.Alpha = math.clamp(target, 0, 1)

		if not record or traveller.Age >= traveller.Life or (traveller.Alpha <= 0.001 and traveller.Age > travelFade) then
			Pool.Release(flock, traveller.Part)
			table.remove(flock.Travellers, index)
			continue
		end

		traveller.At += traveller.Heading * (traveller.Speed * delta)
		traveller.CheckIn -= delta

		if traveller.CheckIn <= 0 then
			traveller.CheckIn = math.max(def.TravelClearEvery, 0.05)

			if not Place.Clear(def, traveller.At) then
				traveller.Life = math.min(traveller.Life, traveller.Age + travelFade)
			end
		end

		local drift = Vector3.new(
			math.noise(phase, traveller.Seed, 0),
			math.noise(0, phase, traveller.Seed) * 0.5,
			math.noise(traveller.Seed, 0, phase)
		) * def.TravelWander

		scatter(def, traveller, traveller.At + drift, scatterers, delta)

		local swell = glow(flock, traveller, record, traveller.Alpha, delta)
		show(flock, traveller, record, traveller.At + drift + traveller.Push, traveller.Alpha, swell, parts, frames)
	end

	if flock.Running then
		if #flock.Bunches < wanted then
			Place.Bunch(flock, origin)
		elseif #flock.Travellers < crossing then
			Place.Traveller(flock, origin)
		end

		return true
	end

	return #flock.Bunches > 0 or #flock.Travellers > 0
end

return Step
