local Budget = require("./Budget")
local Config = require("./Config")
local Placement = require("./Placement")
local Types = require("./Types")

local Chunks = {}

type Placed = { Unit: Types.Unit, At: Vector3 }

local function positionOf(unit: Instance): Vector3?
	if unit:IsA("Model") then
		return unit:GetPivot().Position
	elseif unit:IsA("BasePart") then
		return unit.Position
	end

	return nil
end

local function focusOf(source: Instance, placed: { Placed }): Vector3
	local focus = source:GetAttribute(Config.FocusAttribute)
	if typeof(focus) == "Vector3" then return focus end

	local anchor = Placement.Anchor(source)
	if anchor then return anchor:GetPivot().Position end

	local low, high = Vector3.one * math.huge, -Vector3.one * math.huge

	for _, entry in placed do
		low = low:Min(entry.At)
		high = high:Max(entry.At)
	end

	return if #placed > 0 then (low + high) / 2 else Vector3.zero
end

local function firstFolder(source: Instance): Instance?
	local found: Instance? = source

	for _, segment in Config.First do
		found = found and found:FindFirstChild(segment)
	end

	return found
end

function Chunks.Plan(source: Instance): Types.Plan
	local folders: { Instance } = {}
	local first: { Types.Unit } = {}
	local loose: { Types.Unit } = {}
	local placed: { Placed } = {}
	local early = firstFolder(source)
	local total = 0

	local function walk(folder: Instance, isFirst: boolean)
		for _, child in folder:GetChildren() do
			if child:IsA("Folder") then
				table.insert(folders, child)
				walk(child, isFirst or child == early)
				continue
			end

			local unit: Types.Unit = { Instance = child, Parent = folder, Weight = #child:GetDescendants() + 1 }
			local at = positionOf(child)

			total += unit.Weight
			Budget.Spend()

			if isFirst then
				table.insert(first, unit)
			elseif at then
				table.insert(placed, { Unit = unit, At = at })
			else
				table.insert(loose, unit)
			end
		end
	end

	walk(source, source == early)

	local focus = focusOf(source, placed)
	local byKey: { [Vector3]: { Types.Unit } } = {}
	local keys: { Vector3 } = {}

	for _, entry in placed do
		local key = Vector3.new(math.floor(entry.At.X / Config.CellSize), 0, math.floor(entry.At.Z / Config.CellSize))

		if not byKey[key] then
			byKey[key] = {}
			table.insert(keys, key)
		end

		table.insert(byKey[key], entry.Unit)
	end

	local flat = Vector3.new(focus.X / Config.CellSize - 0.5, 0, focus.Z / Config.CellSize - 0.5)

	table.sort(keys, function(a, b)
		return (a - flat).Magnitude < (b - flat).Magnitude
	end)

	local cells: { { Types.Unit } } = {}

	for _, key in keys do
		table.insert(cells, byKey[key])
	end

	return { Folders = folders, First = first, Loose = loose, Cells = cells, Total = total }
end

return Chunks
