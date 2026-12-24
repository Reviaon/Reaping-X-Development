local VectorMap = {}

export type Voxel = { [string]: { BasePart } }

type Voxels = { [Vector3]: Voxel }

local voxels: Voxels = {}
local size = 50

function VectorMap.Resize(studs: number)
	size = studs
end

function VectorMap.Key(position: Vector3): Vector3
	return Vector3.new(math.floor(position.X / size), math.floor(position.Y / size), math.floor(position.Z / size))
end

function VectorMap.Add(key: Vector3, group: string, part: BasePart)
	local voxel = voxels[key]

	if not voxel then
		voxels[key] = { [group] = { part } }
	elseif not voxel[group] then
		voxel[group] = { part }
	else
		table.insert(voxel[group], part)
	end
end

function VectorMap.Remove(key: Vector3, group: string, part: BasePart)
	local voxel = voxels[key]
	local bucket = voxel and voxel[group]
	if not voxel or not bucket then return end

	for index, stored in bucket do
		if stored == part then
			bucket[index] = bucket[#bucket]
			bucket[#bucket] = nil
			break
		end
	end

	if #bucket == 0 then
		voxel[group] = nil

		if next(voxel) == nil then
			voxels[key] = nil
		end
	end
end

function VectorMap.Members(key: Vector3, group: string): { BasePart }?
	local voxel = voxels[key]

	return if voxel then voxel[group] else nil
end

function VectorMap.Clear()
	table.clear(voxels)
end

function VectorMap.Studs(): number
	return size
end

function VectorMap.InView(camera: Camera, distance: number, callback: (Vector3, Voxel) -> ())
	local frame = camera.CFrame
	local eye = frame.Position
	local right, up = frame.RightVector, frame.UpVector

	local half = distance / 2
	local height = math.tan(math.rad((camera.FieldOfView + 5) / 2)) * distance
	local width = height * (camera.ViewportSize.X / math.max(camera.ViewportSize.Y, 1))
	local far = frame * CFrame.new(0, 0, -distance)
	local topLeft = far * Vector3.new(-width, height, 0)
	local topRight = far * Vector3.new(width, height, 0)
	local bottomLeft = far * Vector3.new(-width, -height, 0)
	local bottomRight = far * Vector3.new(width, -height, 0)

	local box = (frame * CFrame.new(0, 0, -half)):Inverse()
	local rightNormal = up:Cross(bottomRight - eye).Unit
	local leftNormal = up:Cross(bottomLeft - eye).Unit
	local topNormal = right:Cross(eye - topRight).Unit
	local bottomNormal = right:Cross(eye - bottomRight).Unit

	local low = VectorMap.Key(eye:Min(topLeft):Min(topRight):Min(bottomLeft):Min(bottomRight))
	local high = VectorMap.Key(eye:Max(topLeft):Max(topRight):Max(bottomLeft):Max(bottomRight))

	local function seen(point: Vector3): boolean
		local inBox = box * point

		if math.abs(inBox.X) > width or math.abs(inBox.Y) > height or math.abs(inBox.Z) > half then
			return false
		end

		local toward = point - eye

		return rightNormal:Dot(toward) >= 0
			and leftNormal:Dot(toward) <= 0
			and topNormal:Dot(toward) >= 0
			and bottomNormal:Dot(toward) <= 0
	end

	for x = low.X, high.X do
		local xPos = math.clamp(far.X, x * size, x * size + size)

		for y = low.Y, high.Y do
			local yPos = math.clamp(far.Y, y * size, y * size + size)

			for z = low.Z, high.Z do
				if seen(Vector3.new(xPos, yPos, math.clamp(far.Z, z * size, z * size + size))) then
					local exit, left, rightEnd = z - 1, z, high.Z

					while left <= rightEnd do
						local mid = math.floor((left + rightEnd) / 2)

						if seen(Vector3.new(xPos, yPos, math.clamp(far.Z, mid * size, mid * size + size))) then
							exit = mid
							left = mid + 1
						else
							rightEnd = mid - 1
						end
					end

					for fill = z, exit do
						local key = Vector3.new(x, y, fill)
						local voxel = voxels[key]

						if voxel then
							callback(key, voxel)
						end
					end

					break
				end
			end
		end
	end
end

return VectorMap
