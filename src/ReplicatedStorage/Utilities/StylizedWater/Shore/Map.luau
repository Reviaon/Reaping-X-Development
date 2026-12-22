--!native
local Config = require("../Config")
local Format = require("./Format")
local Types = require("../Types")

local Map = {}
Map.__index = Map

local FAR = 1e6

local function spread(distances: { number }, countX: number, countZ: number, stepX: number, stepZ: number)
	local corner = math.sqrt(stepX * stepX + stepZ * stepZ)

	local function relax(index: number, x: number, z: number, dx: number, dz: number, cost: number)
		local nx, nz = x + dx, z + dz

		if nx >= 0 and nx < countX and nz >= 0 and nz < countZ then
			local through = distances[nz * countX + nx + 1] + cost

			if through < distances[index] then
				distances[index] = through
			end
		end
	end

	for z = 0, countZ - 1 do
		for x = 0, countX - 1 do
			local index = z * countX + x + 1
			relax(index, x, z, -1, 0, stepX)
			relax(index, x, z, 0, -1, stepZ)
			relax(index, x, z, -1, -1, corner)
			relax(index, x, z, 1, -1, corner)
		end
	end

	for z = countZ - 1, 0, -1 do
		for x = countX - 1, 0, -1 do
			local index = z * countX + x + 1
			relax(index, x, z, 1, 0, stepX)
			relax(index, x, z, 0, 1, stepZ)
			relax(index, x, z, 1, 1, corner)
			relax(index, x, z, -1, 1, corner)
		end
	end
end

function Map.Read(part: BasePart, surface: Types.Surface): Types.ShoreMap?
	local text = part:GetAttribute(Config.ShoreAttribute)
	if type(text) ~= "string" then return nil end

	local ok, countX, countZ, depths, cuts = pcall(Format.Decode, text)

	if not ok then
		warn(`[StylizedWater] {part:GetFullName()} has no usable shore survey: {countX}`)
		return nil
	end

	local self = setmetatable({}, Map)
	local cells = countX * countZ

	self.CountX, self.CountZ = countX, countZ
	self.StepX, self.StepZ = surface.SizeX / (countX - 1), surface.SizeZ / (countZ - 1)
	self.HalfX, self.HalfZ = surface.SizeX / 2, surface.SizeZ / 2
	self.Cuts = cuts
	self.Depths = table.create(cells, 0)
	self.Distances = table.create(cells, 0)

	for index = 1, cells do
		local depth = Format.Depth(buffer.readu8(depths, index - 1))
		self.Depths[index] = depth
		self.Distances[index] = if depth == 0 then 0 else FAR
	end

	spread(self.Distances, countX, countZ, self.StepX, self.StepZ)

	return (self :: any) :: Types.ShoreMap
end

local function sample(self, values: { number }, x: number, z: number): number
	local countX = self.CountX
	local fx = math.clamp((x + self.HalfX) / self.StepX, 0, countX - 1.001)
	local fz = math.clamp((z + self.HalfZ) / self.StepZ, 0, self.CountZ - 1.001)
	local ix, iz = fx // 1, fz // 1
	local tx, tz = fx - ix, fz - iz
	local index = iz * countX + ix + 1
	local a, b, c, d = values[index], values[index + 1], values[index + countX], values[index + countX + 1]
	local top, bottom = a + (b - a) * tx, c + (d - c) * tx

	return top + (bottom - top) * tz
end

function Map:Depth(x: number, z: number): number
	return sample(self, self.Depths, x, z)
end

function Map:Distance(x: number, z: number): number
	return sample(self, self.Distances, x, z)
end

function Map:Solid(x: number, z: number): boolean
	if x < 0 or z < 0 or x >= self.CountX or z >= self.CountZ then return false end

	return self.Depths[z * self.CountX + x + 1] == 0
end

return Map
