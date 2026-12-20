--!native
local NoiseTable = {}

local cache: { [string]: buffer } = {}

local function build(seed: number, size: number, firstPeriod: number, octaves: number): buffer
	local values = table.create(size * size, 0)
	local rng = Random.new(seed)
	local amplitude, period = 1, firstPeriod
	for _ = 1, octaves do
		local gx, gy = table.create(period * period, 0), table.create(period * period, 0)
		for k = 1, period * period do
			local angle = rng:NextNumber() * math.pi * 2
			gx[k], gy[k] = math.cos(angle), math.sin(angle)
		end
		for y = 0, size - 1 do
			local fy = y / size * period
			local j0 = fy // 1
			local ty = fy - j0
			local j1 = (j0 + 1) % period
			local sy = ty * ty * ty * (ty * (ty * 6 - 15) + 10)
			for x = 0, size - 1 do
				local fx = x / size * period
				local i0 = fx // 1
				local tx = fx - i0
				local i1 = (i0 + 1) % period
				local sx = tx * tx * tx * (tx * (tx * 6 - 15) + 10)
				local k00, k10 = j0 * period + i0 + 1, j0 * period + i1 + 1
				local k01, k11 = j1 * period + i0 + 1, j1 * period + i1 + 1
				local n00 = gx[k00] * tx + gy[k00] * ty
				local n10 = gx[k10] * (tx - 1) + gy[k10] * ty
				local n01 = gx[k01] * tx + gy[k01] * (ty - 1)
				local n11 = gx[k11] * (tx - 1) + gy[k11] * (ty - 1)
				local a = n00 + (n10 - n00) * sx
				local b = n01 + (n11 - n01) * sx
				local index = y * size + x + 1
				values[index] += (a + (b - a) * sy) * amplitude
			end
		end
		amplitude *= 0.5
		period *= 2
	end
	local peak = 1e-6
	for _, value in values do
		peak = math.max(peak, math.abs(value))
	end
	local data = buffer.create(size * size * 4)
	for index, value in values do
		buffer.writef32(data, (index - 1) * 4, value / peak)
	end
	return data
end

function NoiseTable.Get(seed: number, size: number, firstPeriod: number, octaves: number): buffer
	local key = `{seed}:{size}:{firstPeriod}:{octaves}`
	local data = cache[key]
	if not data then
		data = build(seed, size, firstPeriod, octaves)
		cache[key] = data
	end
	return data
end

function NoiseTable.Sample(data: buffer, size: number, u: number, v: number): number
	local fx = (u % 1) * size
	local fy = (v % 1) * size
	local x0 = fx // 1
	local y0 = fy // 1
	local tx = fx - x0
	local ty = fy - y0
	local x1 = (x0 + 1) % size
	local y1 = (y0 + 1) % size
	local a = buffer.readf32(data, (y0 * size + x0) * 4)
	local b = buffer.readf32(data, (y0 * size + x1) * 4)
	local c = buffer.readf32(data, (y1 * size + x0) * 4)
	local d = buffer.readf32(data, (y1 * size + x1) * 4)
	local top = a + (b - a) * tx
	return top + ((c + (d - c) * tx) - top) * ty
end

return NoiseTable

