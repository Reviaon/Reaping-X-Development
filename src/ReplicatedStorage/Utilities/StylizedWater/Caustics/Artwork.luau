--!native
local AssetService = game:GetService("AssetService")

local NoiseTable = require("../Waves/NoiseTable")
local Types = require("../Types")

local Artwork = {}

local exp, sqrt, clamp = math.exp, math.sqrt, math.clamp
local sample = NoiseTable.Sample

local function smooth(a: number, b: number, v: number): number
	local q = clamp((v - a) / (b - a), 0, 1)
	return q * q * (3 - 2 * q)
end

local function byte(v: number): number
	return math.floor(clamp(v, 0, 1) * 255 + 0.5)
end

local function rgba(pixels: buffer, at: number, r: number, g: number, b: number, a: number)
	buffer.writeu8(pixels, at, byte(r))
	buffer.writeu8(pixels, at + 1, byte(g))
	buffer.writeu8(pixels, at + 2, byte(b))
	buffer.writeu8(pixels, at + 3, byte(a))
end

local function sites(seed: number, count: number)
	local rng = Random.new(seed)
	local xs, ys = table.create(count * count, 0), table.create(count * count, 0)
	for i = 1, count * count do
		xs[i] = rng:NextNumber(0.1, 0.9)
		ys[i] = rng:NextNumber(0.1, 0.9)
	end
	return xs, ys
end

local function distances(px: number, py: number, count: number, xs: {number}, ys: {number}): (number, number, number, number)
	local cx, cy = math.floor(px), math.floor(py)
	local a, b, c, d = 10, 10, 10, 10
	for oy = -1, 1 do
		local gy = cy + oy
		local row = gy % count * count + 1
		for ox = -1, 1 do
			local gx = cx + ox
			local i = row + gx % count
			local dx, dy = gx + xs[i] - px, gy + ys[i] - py
			local r = dx * dx + dy * dy
			if r < a then
				a, b, c, d = r, a, b, c
			elseif r < b then
				b, c, d = r, b, c
			elseif r < c then
				c, d = r, c
			elseif r < d then
				d = r
			end
		end
	end
	local f = sqrt(a)
	return f, sqrt(b) - f, sqrt(c) - f, sqrt(d) - f
end

local function fleck(u: number, v: number, scale: number, density: number): number
	local x, y = u * scale, v * scale
	local k = math.floor(x) + math.floor(y) * scale
	local h = (math.sin(k * 113.63 + 42.49) * 43137.113) % 1
	if h > density then
		return 0
	end
	local dx = x % 1 - (0.2 + 0.6 * (h * 123.38 % 1))
	local dy = y % 1 - (0.2 + 0.6 * (h * 317.67 % 1))
	local q = (dx * dx + dy * dy) / (0.002 + 0.009 * (h * 147.2 % 1))
	return 0.68 * exp(-q) + 0.28 * exp(-0.18 * q)
end

function Artwork.Web(s: Types.Settings, kind: string, pixels: buffer, w: number, h: number, motion: Types.WebMotion?)
	local foam, bed = kind == "Foam", kind == "Bed"
	local mask = kind == "Mask"
	local cells = if foam then 18 else s.Cells
	local rows = if foam then cells * h / w else cells
	local seed = s.Seed + (if bed then 111 elseif foam then 82 else 0)
	local xs, ys = sites(seed, cells)
	local n = s.NoiseSize
	local noise = NoiseTable.Get(seed + 23, n, s.NoisePeriod, s.NoiseOctaves)
	local dark, light, halo, line = s.DeepColor, s.ShallowColor, s.GlowColor, s.LineColor
	local aa = if motion then motion.AA else math.max(0.004, 0.78 * cells / w)
	local gap, full = s.GapOpacity, s.LineOpacity
	local rowsPerStep = if motion then 4 else 12
	for y = 0, h - 1 do
		local v = (y + 0.5) / h
		local t = (y + 0.5) / w
		for x = 0, w - 1 do
			local u = (x + 0.5) / w
			local a = sample(noise, n, u, t)
			local b = sample(noise, n, u + 0.53, t + 0.22)
			local c = sample(noise, n, u * 2 + 0.26, t * 2 + 0.37)
			local d = sample(noise, n, u * 2 + 0.74, t * 2 + 0.93)
			local px = u * cells + a * 0.68 + c * 0.177
			local py = v * rows + b * 0.68 + d * 0.177
			local r, edge, third, fourth = distances(px, py, cells, xs, ys)
			local widthNoise = sample(noise, n, u * 3 + 0.23, t * 3 + 0.51)
			local current = sample(noise, n, u + 0.77, t + 0.61)
			local width = s.LineWidth * clamp(1 + s.LineVariation * (widthNoise * 2.2 + c * 0.8), 0.12, 2.25)
			local join = if foam then 0.18 elseif bed then 0.083 else 0.112
			local rim = edge - join * math.log(1 + exp((edge - third) / join) + exp((edge - fourth) / join))
			local strength = 0.03 + 0.97 * smooth(-0.44, 0.23, current + 0.27 * d)
			local glow = exp(-math.max(0, rim) / math.max(0.01, s.GlowWidth))
			local core = 1 - smooth(width - aa, width + aa, rim)
			local dust = fleck(u, t, 42, 0.095)
			local at = (y * w + x) * 4
			if foam then
				local wave = v + 0.27 * c + 0.12 * widthNoise + 0.08 * d
				local lace = 1 - smooth(0.06, 0.1, rim)
				local froth = 1 - smooth(0.11, 0.26, wave + 0.09 * r)
				local spray = fleck(u, t, 59, 0.71)
				local lip = 1 - smooth(0.01, 0.055, math.abs(wave - 0.37))
				local opacity = math.max(froth, lace * (1 - smooth(0.19, 0.53, wave)), spray * 1.8, lip * 0.64)
				rgba(pixels, at, 1, 1, 1, math.min(1, opacity) * (1 - smooth(0.54, 0.94, v)))
			elseif bed then
				local caustic = exp(-math.abs(rim - 0.015) * 32) * 0.82 + 0.38 * glow
				rgba(pixels, at, 1, 1, 1, caustic * strength)
			else
				local webAlpha = core * strength
				local pool = smooth(-0.22, 0.91, a + 0.42 * c + 0.17 * widthNoise)
				local rays = smooth(0.23, 0.93, b * 0.36 + d + 0.16 * a)
				local depth = 0.1 + pool * 0.79 + rays * 0.33 + 0.08 * glow
				local bloom = glow * (0.09 + pool * 0.12) * strength + 0.11 * rays
				local mix = math.min(1, webAlpha + dust * 0.67)
				local base = dark:Lerp(light, math.min(1, depth)):Lerp(halo, bloom)
				if motion then
					local margin = width - rim
					if margin > -aa - motion.Growth and margin < aa + motion.Erosion then
						local first = u * 7 + t * 3 + a * 1.34 + c * 0.42
						local second = t * 8 - u * 4 + b * 1.51 + d * 0.48
						motion:Add(at, first, second, margin / aa, base, line, strength, dust * 0.67, bloom)
					end
				end
				if mask then
					rgba(pixels, at, 1, 1, 1, math.max(mix, bloom))
				else
					local color = base:Lerp(line, mix)
					rgba(pixels, at, color.R, color.G, color.B, gap + (full - gap) * mix)
				end
			end
		end
		if (y + 1) % rowsPerStep == 0 then
			task.wait()
		end
	end
end

local function ripples(s: Types.Settings, kind: string, pixels: buffer, size: number)
	local n = 256
	local noise = NoiseTable.Get(s.Seed + 42, n, 9, 4)
	local function height(u: number, v: number): number
		return sample(noise, n, u + v, v * 2) * 0.4
			+ sample(noise, n, u * 2 + v + 0.24, v * 4 - u) * 0.21
			+ sample(noise, n, u * 4 - v, v * 7 + 0.7) * 0.09
	end
	local delta = 1 / 1024
	for y = 0, size - 1 do
		local v = (y + 0.5) / size
		for x = 0, size - 1 do
			local u = (x + 0.5) / size
			local at = (y * size + x) * 4
			if kind == "Normal" then
				local dx = height(u + delta, v) - height(u - delta, v)
				local dy = height(u, v + delta) - height(u, v - delta)
				local normal = Vector3.new(-dx * 0.62, dy * 0.62, 1).Unit
				rgba(pixels, at, 0.5 + 0.5 * normal.X, 0.5 + 0.5 * normal.Y, 0.5 + 0.5 * normal.Z, 1)
			else
				local amount = 0.154 + 0.036 * sample(noise, n, u, v) + 0.043 * height(u, v)
				rgba(pixels, at, amount, amount, amount, 1)
			end
		end
		if y % 16 == 15 then
			task.wait()
		end
	end
end

function Artwork.Draw(s: Types.Settings, kind: string, size: number): EditableImage
	local height = if kind == "Foam" then math.floor(size / 4) else size
	local extent = Vector2.new(size, height)
	local pixels = buffer.create(size * height * 4)
	if kind == "Normal" or kind == "Roughness" then
		ripples(s, kind, pixels, size)
	else
		Artwork.Web(s, kind, pixels, size, height, nil)
	end
	local image = assert(AssetService:CreateEditableImage({Size = extent}), "Water texture memory limit")
	image:WritePixelsBuffer(Vector2.zero, extent, pixels)
	return image
end

return Artwork

