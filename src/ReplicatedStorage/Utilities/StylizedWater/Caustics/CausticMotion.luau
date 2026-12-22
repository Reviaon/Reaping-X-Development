--!native
local AssetService = game:GetService("AssetService")

local Artwork = require("./Artwork")
local Types = require("../Types")

local CausticMotion = {}
CausticMotion.__index = CausticMotion

local TAU = 2 * math.pi
local LEVELS = 12
local STRIDE = 9 + 4 * (LEVELS + 1)
local BLOCK = 2048 * STRIDE
local floor, clamp = math.floor, math.clamp
local read, write = buffer.readu32, buffer.writeu32

local function pack(base: Color3, line: Color3, amount: number, mask: boolean, bloom: number, gap: number, full: number): number
	if mask then
		return 0xFFFFFF + floor(math.max(amount, bloom) * 255 + 0.5) * 0x1000000
	end
	local color = base:Lerp(line, amount)
	return floor((gap + (full - gap) * amount) * 255 + 0.5) * 0x1000000 + floor(color.R * 255 + 0.5) + floor(color.G * 255 + 0.5) * 256 + floor(color.B * 255 + 0.5) * 65536
end

function CausticMotion:Add(at: number, first: number, second: number, margin: number, base: Color3, line: Color3, strength: number, dust: number, bloom: number)
	local gap, full = self.Gap, self.Full
	local lo = pack(base, line, dust, self.Mask, bloom, gap, full)
	local hi = pack(base, line, math.min(1, dust + strength), self.Mask, bloom, gap, full)
	if lo == hi then
		return
	end
	if self.Cursor == BLOCK then
		table.insert(self.Blocks, buffer.create(BLOCK))
		self.Cursor = 0
	end
	local data, i = self.Blocks[#self.Blocks], self.Cursor
	local phase = floor(first * 64 + 0.5) % 64 + (floor(second * 64 + 0.5) % 64) * 64
	write(data, i, at)
	buffer.writeu16(data, i + 4, phase)
	buffer.writei16(data, i + 6, clamp(math.round(margin * 512), -32767, 32767))
	buffer.writeu8(data, i + 8, 255)
	write(data, i + 9, lo)
	for level = 1, LEVELS - 1 do
		local q = level / LEVELS
		local amount = math.min(1, dust + strength * q * q * (3 - 2 * q))
		write(data, i + 9 + level * 4, pack(base, line, amount, self.Mask, bloom, gap, full))
	end
	write(data, i + 9 + LEVELS * 4, hi)
	self.Cursor = i + STRIDE
end

function CausticMotion:Begin(tickId: number)
	self.Tick = tickId
	local t = tickId / self.FPS * self.Speed
	local phaseA, phaseB = (t * 0.32) % 1, (t * 0.473) % 1
	local first, second, offsets = self.First, self.Second, self.Offsets
	for i = 0, 63 do
		first[i + 1] = 0.56 * math.sin(TAU * (i / 64 + phaseA))
		second[i + 1] = 0.44 * math.sin(TAU * (i / 64 - phaseB))
	end
	local scale = self.Scale
	for y = 0, 63 do
		local v = second[y + 1]
		for x = 1, 64 do
			local f = first[x] + v
			local pinch = math.min(f, 0)
			offsets[64 * y + x] = (0.19 + f * 0.52 - 1.62 * pinch * pinch) * scale
		end
	end
end

function CausticMotion:Update(now: number)
	if self.Last == now then
		return
	end
	local dt = if self.Last then now - self.Last else 1
	self.Last = now
	local tickId = floor(now * self.FPS)
	if not self.NextBlock or dt > 0.25 then
		if self.Tick == tickId then
			return
		end
		self:Begin(tickId)
		self.NextBlock = 1
	end
	local pixels, blocks, offsets = self.Pixels, self.Blocks, self.Offsets
	local budget = math.max(1, math.ceil(#blocks * clamp(dt * self.FPS, 1 / 8, 1)))
	local finish = math.min(#blocks, self.NextBlock + budget - 1)
	for index = self.NextBlock, finish do
		local data = blocks[index]
		local last = if index == #blocks then self.Cursor else BLOCK
		for i = 0, last - STRIDE, STRIDE do
			local d = buffer.readi16(data, i + 6) + offsets[buffer.readu16(data, i + 4) + 1]
			local level = clamp(floor(d * (LEVELS / 1024) + (LEVELS + 1) * 0.5), 0, LEVELS)
			if buffer.readu8(data, i + 8) ~= level then
				buffer.writeu8(data, i + 8, level)
				write(pixels, read(data, i), read(data, i + 9 + level * 4))
			end
		end
	end
	if finish < #blocks then
		self.NextBlock = finish + 1
		return
	end
	self.NextBlock = nil
	self.Image:WritePixelsBuffer(Vector2.zero, self.Size, pixels)
end

function CausticMotion.new(s: Types.Settings)
	local size = clamp(math.round(s.TextureSize), 64, 1024)
	local amount = clamp(s.CausticBreakup, 0, 2) * s.LineWidth
	local aa = math.max(0.004, s.LineSoftness * s.Cells / size)
	local self = setmetatable({
		Size = Vector2.new(size, size),
		Pixels = buffer.create(size * size * 4),
		Blocks = {} :: {buffer},
		Cursor = BLOCK,
		Mask = s.TintMask,
		Gap = s.GapOpacity,
		Full = s.LineOpacity,
		First = table.create(64, 0),
		Second = table.create(64, 0),
		Offsets = table.create(4096, 0),
		FPS = clamp(s.CausticFPS, 1, 60),
		Speed = s.CausticBreakupSpeed,
		Growth = amount * 0.71,
		Erosion = amount * 1.95,
		AA = aa,
		Scale = 512 * amount / aa,
	}, CausticMotion)
	local image = assert(AssetService:CreateEditableImage({Size = self.Size}), "Water animation memory limit")
	self.Image = image
	Artwork.Web(s, if self.Mask then "Mask" else "Surface", self.Pixels, size, size, self)
	self:Update(workspace:GetServerTimeNow())
	return self
end

function CausticMotion:Destroy()
	self.Image:Destroy()
end

return CausticMotion
