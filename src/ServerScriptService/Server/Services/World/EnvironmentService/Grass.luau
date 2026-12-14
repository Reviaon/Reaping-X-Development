local CollectionService = game:GetService("CollectionService")

local Config = require("./Config")

local Grass = {}

export type Tuft = { Part: BasePart, Base: Vector3, Key: Vector3, Turn: CFrame, Size: Vector3 }

local tufts: { [BasePart]: Tuft } = {}
local cells: { [Vector3]: { Tuft } } = {}
local watching = false

local function cellOf(x: number, z: number): Vector3
	return Vector3.new(math.floor(x / Config.TrampleCell), 0, math.floor(z / Config.TrampleCell))
end

local function add(part: Instance)
	if not part:IsA("BasePart") or tufts[part] or not part:IsDescendantOf(workspace) then return end

	local base = Vector3.new(part.Position.X, part.Position.Y - part.Size.Y / 2, part.Position.Z)
	local tuft: Tuft = { Part = part, Base = base, Key = cellOf(base.X, base.Z), Turn = part.CFrame.Rotation, Size = part.Size }

	tufts[part] = tuft
	cells[tuft.Key] = cells[tuft.Key] or {}
	table.insert(cells[tuft.Key], tuft)
end

local function remove(part: Instance)
	local tuft = if part:IsA("BasePart") then tufts[part] else nil
	if not tuft then return end

	tufts[part :: BasePart] = nil

	local list = cells[tuft.Key]
	local index = list and table.find(list, tuft)

	if list and index then
		list[index] = list[#list]
		list[#list] = nil

		if #list == 0 then
			cells[tuft.Key] = nil
		end
	end
end

function Grass.Watch()
	if watching then return end
	watching = true

	CollectionService:GetInstanceAddedSignal(Config.TrampleTag):Connect(add)
	CollectionService:GetInstanceRemovedSignal(Config.TrampleTag):Connect(remove)

	for _, part in CollectionService:GetTagged(Config.TrampleTag) do
		add(part)
	end
end

function Grass.Any(): boolean
	return next(cells) ~= nil
end

function Grass.Each(point: Vector3, reach: number, visit: (Tuft) -> ())
	local span = math.ceil(reach / Config.TrampleCell)
	local centre = cellOf(point.X, point.Z)

	for dx = -span, span do
		for dz = -span, span do
			local list = cells[centre + Vector3.new(dx, 0, dz)]

			if list then
				for _, tuft in list do
					visit(tuft)
				end
			end
		end
	end
end

function Grass.Covering(point: Vector3, share: number, height: number): number
	local count = 0

	Grass.Each(point, Config.GrassReach, function(tuft)
		local spot = (CFrame.new(tuft.Base) * tuft.Turn):PointToObjectSpace(point)

		if math.abs(spot.X) <= tuft.Size.X / 2 * share and math.abs(spot.Z) <= tuft.Size.Z / 2 * share and math.abs(spot.Y) <= height then
			count += 1
		end
	end)

	return count
end

return Grass
