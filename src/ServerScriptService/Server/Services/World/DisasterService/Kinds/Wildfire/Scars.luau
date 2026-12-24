local CollectionService = game:GetService("CollectionService")

local Jloader = require("@game/ReplicatedStorage/JLoader")
local Disaster = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Disaster")

local Config = require("./Config")
local Types = require("../../Types")

type Scar = { Part: BasePart, At: number, Leaf: boolean }

local Scars = {}

local scars: { Scar } = {}
local reached = 1
local round = 0
local green: { [BasePart]: Color3 } = {}

function Scars.Drop()
	round += 1
	scars, reached = {}, 1
end

function Scars.Gather(plan: Types.Plan, definition: Types.Definition, map: Instance)
	Scars.Drop()

	local mine, looked = round, 0
	local found: { Scar } = {}

	local function sweep(tag: string, leaf: boolean)
		for _, part in CollectionService:GetTagged(tag) do
			looked += 1

			if looked % Config.Batch == 0 then
				task.wait()
				if round ~= mine then return end
			end

			if not part:IsA("BasePart") or not part:IsDescendantOf(map) then continue end

			local at = Disaster.Sweep.Arrives(plan, definition, part.Position.X, part.Position.Z)

			if at then
				table.insert(found, { Part = part, At = at, Leaf = leaf })
			end
		end
	end

	for _, tag in Config.Plants do
		sweep(tag, false)
	end

	sweep(Config.Leaves, true)
	if round ~= mine then return end

	table.sort(found, function(a, b)
		return a.At < b.At
	end)

	scars = found
end

local function blacken(part: BasePart)
	if green[part] then return end

	local leaf, shade = Config.Leaf, 1 + (math.random() * 2 - 1) * Config.Shade

	green[part] = part.Color
	part.Color = Color3.new(leaf.R * shade, leaf.G * shade, leaf.B * shade)
end

function Scars.Step(plan: Types.Plan, definition: Types.Definition, now: number)
	local FireService = Jloader.GetService("FireService")

	for index = reached, math.min(reached + Config.Each - 1, #scars) do
		local scar = scars[index]
		if scar.At > now or scar.At > plan.Until then return end

		reached = index + 1
		if not scar.Part:IsDescendantOf(workspace) then continue end

		if scar.Leaf then
			blacken(scar.Part)
		else
			FireService:Char(scar.Part, definition.Last)
		end
	end
end

function Scars.Restore()
	for part, color in green do
		if part:IsDescendantOf(workspace) then
			part.Color = color
		end
	end

	table.clear(green)
end

return Scars
