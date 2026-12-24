--[[@
	**Cells**: which cells of a layer's grid are alight now, nearest the camera first
	- Each cell's place and the time the front reaches it are worked out once per disaster and kept
	- One the ground can't be found under yet (not streamed in), or over water, isn't drawn
]]
local CollectionService = game:GetService("CollectionService")

local Disaster = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Disaster")
local Water = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Water")

local Config = require("./Config")
local DisasterTypes = require("../../Types")
local Types = require("./Types")

local Cells = {}

local RETRY = 1
local ARC = 4

local known: { [string]: { Types.Spot } } = {}
local tried: { [Types.Spot]: number } = {}
local rays = RaycastParams.new()

rays.FilterType = Enum.RaycastFilterType.Include
rays.RespectCanCollide = true

local function bounds(plan: DisasterTypes.Plan): (Vector2, Vector2)
	local least, most = Vector2.one * math.huge, Vector2.one * -math.huge

	for step = -ARC, ARC do
		local angle = plan.Bearing + plan.Half * step / ARC
		local way = Vector2.new(math.cos(angle), math.sin(angle))

		for _, radius in { plan.From, plan.To } do
			least, most = least:Min(way * radius), most:Max(way * radius)
		end
	end

	return least, most
end

local function gather(layer: Types.Grid, plan: DisasterTypes.Plan, definition: DisasterTypes.Definition): { Types.Spot }
	local spots: { Types.Spot } = {}
	local random = Random.new(plan.Seed * 100)
	local cell = layer.Cell
	local least, most = bounds(plan)

	for column = math.floor(least.X / cell), math.ceil(most.X / cell) do
		for row = math.floor(least.Y / cell), math.ceil(most.Y / cell) do
			local x = plan.Centre.X + (column + random:NextNumber(-Config.Jitter, Config.Jitter)) * cell
			local z = plan.Centre.Z + (row + random:NextNumber(-Config.Jitter, Config.Jitter)) * cell
			local at = Disaster.Sweep.Arrives(plan, definition, x, z)

			if at then
				table.insert(spots, { Key = `{column},{row}`, At = at, X = x, Z = z, Away = 0 })
			end
		end
	end

	table.sort(spots, function(a, b)
		return a.At < b.At
	end)

	return spots
end

local function folder(): Instance?
	local found: Instance? = workspace

	for _, segment in Config.Ground.Folder do
		found = found and found:FindFirstChild(segment)
	end

	return found
end

local function leafy(part: Instance): boolean
	for _, tag in Config.Ground.Through do
		if CollectionService:HasTag(part, tag) then return true end
	end

	return false
end

local function floor(spot: Types.Spot, height: number): Vector3?
	local ground = Config.Ground
	local from, lowest = height + ground.Up, height + ground.Up - ground.Down

	for _ = 1, ground.Tries do
		local hit = workspace:Raycast(Vector3.new(spot.X, from, spot.Z), Vector3.new(0, lowest - from, 0), rays)
		if not hit then return nil end
		if not leafy(hit.Instance) then return hit.Position end

		from = hit.Position.Y - ground.Skip
	end

	return nil
end

local function settle(spot: Types.Spot, height: number, now: number)
	if spot.Ground or now - (tried[spot] or -math.huge) < RETRY then return end
	tried[spot] = now

	local at = floor(spot, height)

	if at and not Water.At(at, 0) then
		spot.Ground = at
	end
end

function Cells.Alight(name: string, layer: Types.Grid, plan: DisasterTypes.Plan, definition: DisasterTypes.Definition, now: number): { Types.Spot }
	known[name] = known[name] or gather(layer, plan, definition)

	local map = folder()
	rays.FilterDescendantsInstances = if map then { workspace.Terrain, map } else { workspace.Terrain }

	local eye = workspace.CurrentCamera.CFrame.Position
	local found: { Types.Spot } = {}

	for _, spot in known[name] do
		if spot.At > now then break end
		if spot.At > plan.Until and now >= plan.Until then continue end
		if now > spot.At + definition.Last + layer.Late then continue end

		local dx, dz = spot.X - eye.X, spot.Z - eye.Z
		spot.Away = math.sqrt(dx * dx + dz * dz)

		if spot.Away >= layer.Near and spot.Away <= layer.Range then
			table.insert(found, spot)
		end
	end

	table.sort(found, function(a, b)
		return a.Away < b.Away
	end)

	local chosen: { Types.Spot } = {}

	for _, spot in found do
		if #chosen >= layer.Most then break end
		settle(spot, plan.Centre.Y, now)

		if spot.Ground then
			table.insert(chosen, spot)
		end
	end

	return chosen
end

function Cells.Forget()
	table.clear(known)
	table.clear(tried)
end

return Cells
