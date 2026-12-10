local CollectionService = game:GetService("CollectionService")

local Anchors = {}

type Grid = {
	Cell: number,
	Cells: { [Vector3]: { BasePart } },
	Count: number,
}

local grids: { [string]: Grid } = {}

local function keyOf(grid: Grid, position: Vector3): Vector3
	return Vector3.new(math.floor(position.X / grid.Cell), 0, math.floor(position.Z / grid.Cell))
end

local function add(grid: Grid, instance: Instance)
	if not instance:IsA("BasePart") or not instance:IsDescendantOf(workspace) then return end

	local key = keyOf(grid, instance.Position)
	local cell = grid.Cells[key]

	if not cell then
		cell = {}
		grid.Cells[key] = cell
	end

	table.insert(cell, instance)
	grid.Count += 1
end

local function remove(grid: Grid, instance: Instance)
	if not instance:IsA("BasePart") then return end

	local cell = grid.Cells[keyOf(grid, instance.Position)]
	local index = cell and table.find(cell, instance)
	if not index then return end

	cell[index] = cell[#cell]
	cell[#cell] = nil
	grid.Count -= 1
end

local function watch(tag: string, size: number): Grid
	local grid = grids[tag]
	if grid then return grid end

	grid = { Cell = size, Cells = {}, Count = 0 }
	grids[tag] = grid

	for _, instance in CollectionService:GetTagged(tag) do
		add(grid, instance)
	end

	CollectionService:GetInstanceAddedSignal(tag):Connect(function(instance)
		add(grid, instance)
	end)

	CollectionService:GetInstanceRemovedSignal(tag):Connect(function(instance)
		remove(grid, instance)
	end)

	return grid
end

local function near(grid: Grid, origin: Vector3, far: number): ({ { BasePart } }, number)
	local lists = {}
	local total = 0
	local low = keyOf(grid, origin - Vector3.new(far, 0, far))
	local high = keyOf(grid, origin + Vector3.new(far, 0, far))

	for x = low.X, high.X do
		for z = low.Z, high.Z do
			local cell = grid.Cells[Vector3.new(x, 0, z)]

			if cell and #cell > 0 then
				table.insert(lists, cell)
				total += #cell
			end
		end
	end

	return lists, total
end

local function pickFrom(lists: { { BasePart } }, total: number, rng: Random): BasePart?
	if total <= 0 then return nil end

	local index = rng:NextInteger(1, total)

	for _, list in lists do
		if index <= #list then
			return list[index]
		end

		index -= #list
	end

	return nil
end

function Anchors.Any(def: any, origin: Vector3, radius: number): boolean
	for tag in def.Anchors do
		local lists = near(watch(tag, def.AnchorCell), origin, radius)

		for _, list in lists do
			for _, part in list do
				local offset = part.Position - origin

				if Vector3.new(offset.X, 0, offset.Z).Magnitude <= radius then return true end
			end
		end
	end

	return false
end

function Anchors.Pick(def: any, rng: Random, origin: Vector3, radius: number): BasePart?
	local choices = {}
	local weight = 0

	for tag, share in def.Anchors do
		local lists, total = near(watch(tag, def.AnchorCell), origin, radius)

		if total > 0 then
			table.insert(choices, { Lists = lists, Total = total, Share = share })
			weight += share
		end
	end

	if weight <= 0 then return nil end

	local roll = rng:NextNumber(0, weight)

	for _, choice in choices do
		roll -= choice.Share
		if roll > 0 then continue end

		local part = pickFrom(choice.Lists, choice.Total, rng)
		return if part and part.Parent then part else nil
	end

	return nil
end

return Anchors
