local EncodingService = game:GetService("EncodingService")

local Format = {}

local VERSION = 1
local HEADER = 7
local STEP = 0.25
local AXES: { { number } } = { { 1, 0 }, { 0, 1 } }

local function crossings(countX: number, countZ: number, solid: (index: number) -> boolean, visit: (key: number, x: number, z: number, axis: number) -> ())
	for axis, step in AXES do
		for z = 0, countZ - 1 - step[2] do
			for x = 0, countX - 1 - step[1] do
				if solid(z * countX + x) ~= solid((z + step[2]) * countX + x + step[1]) then
					visit((z * countX + x) * 2 + axis - 1, x, z, axis)
				end
			end
		end
	end
end

Format.Crossings = crossings
Format.Axes = AXES

function Format.Depth(value: number): number
	return value * STEP
end

function Format.Pack(depth: number): number
	return math.clamp(math.round(depth / STEP), 1, 255)
end

function Format.Encode(countX: number, countZ: number, depths: buffer, cuts: { [number]: number }): string
	local cells = countX * countZ
	local list: { number } = {}

	crossings(countX, countZ, function(index)
		return buffer.readu8(depths, index) == 0
	end, function(key)
		table.insert(list, math.clamp(math.round((cuts[key] or 0.5) * 255), 0, 255))
	end)

	local raw = buffer.create(HEADER + cells + #list)
	buffer.writeu8(raw, 0, VERSION)
	buffer.writeu16(raw, 1, countX)
	buffer.writeu16(raw, 3, countZ)
	buffer.writeu16(raw, 5, 0)
	buffer.copy(raw, HEADER, depths, 0, cells)

	for index, value in list do
		buffer.writeu8(raw, HEADER + cells + index - 1, value)
	end

	local packed = EncodingService:CompressBuffer(raw, (Enum :: any).CompressionAlgorithm.Zstd)

	return buffer.tostring(EncodingService:Base64Encode(packed))
end

function Format.Decode(text: string): (number, number, buffer, { [number]: number })
	local packed = EncodingService:Base64Decode(buffer.fromstring(text))
	local raw = EncodingService:DecompressBuffer(packed, (Enum :: any).CompressionAlgorithm.Zstd)

	assert(buffer.readu8(raw, 0) == VERSION, "shore survey was written by another version")

	local countX, countZ = buffer.readu16(raw, 1), buffer.readu16(raw, 3)
	local cells = countX * countZ
	local depths = buffer.create(cells)
	local cuts: { [number]: number } = {}
	local cursor = HEADER + cells

	buffer.copy(depths, 0, raw, HEADER, cells)

	crossings(countX, countZ, function(index)
		return buffer.readu8(depths, index) == 0
	end, function(key)
		cuts[key] = buffer.readu8(raw, cursor) / 255
		cursor += 1
	end)

	return countX, countZ, depths, cuts
end

return Format
