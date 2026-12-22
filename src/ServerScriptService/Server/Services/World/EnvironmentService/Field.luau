local CollectionService = game:GetService("CollectionService")

local Config = require("./Config")
local Types = require("./Types")

local Field = {}
Field.__index = Field

local function cellOf(x: number, z: number): Vector3
	return Vector3.new(math.floor(x / Config.TrampleCell), 0, math.floor(z / Config.TrampleCell))
end

function Field.new(tag: string, accept: ((BasePart) -> boolean)?)
	return setmetatable({
		Tag = tag,
		Accept = accept,
		Plants = {} :: { [BasePart]: Types.Plant },
		Cells = {} :: { [Vector3]: { Types.Plant } },
		Watching = false,
	}, Field)
end

function Field:_add(part: Instance)
	if not part:IsA("BasePart") or self.Plants[part] or not part:IsDescendantOf(workspace) then return end
	if self.Accept and not self.Accept(part) then return end

	local base = Vector3.new(part.Position.X, part.Position.Y - part.Size.Y / 2, part.Position.Z)
	local plant: Types.Plant = { Part = part, Base = base, Key = cellOf(base.X, base.Z), Turn = part.CFrame.Rotation, Size = part.Size }

	self.Plants[part] = plant
	self.Cells[plant.Key] = self.Cells[plant.Key] or {}
	table.insert(self.Cells[plant.Key], plant)
end

function Field:_remove(part: Instance)
	local plant = self.Plants[part]
	if not plant then return end

	self.Plants[part] = nil

	local list = self.Cells[plant.Key]
	local index = list and table.find(list, plant)

	if list and index then
		list[index] = list[#list]
		list[#list] = nil

		if #list == 0 then
			self.Cells[plant.Key] = nil
		end
	end
end

function Field:Watch()
	if self.Watching then return end
	self.Watching = true

	CollectionService:GetInstanceAddedSignal(self.Tag):Connect(function(part)
		self:_add(part)
	end)

	CollectionService:GetInstanceRemovedSignal(self.Tag):Connect(function(part)
		self:_remove(part)
	end)

	for _, part in CollectionService:GetTagged(self.Tag) do
		self:_add(part)
	end
end

function Field:Any(): boolean
	return next(self.Cells) ~= nil
end

function Field:Each(point: Vector3, reach: number, visit: (Types.Plant) -> ())
	local span = math.ceil(reach / Config.TrampleCell)
	local centre = cellOf(point.X, point.Z)

	for dx = -span, span do
		for dz = -span, span do
			local list = self.Cells[centre + Vector3.new(dx, 0, dz)]

			if list then
				for _, plant in list do
					visit(plant)
				end
			end
		end
	end
end

return Field
