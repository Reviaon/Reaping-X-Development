--[[@
	**Scatter**: sticks and stones lying about the arena
	- **Only round the players:** the arena is a grid of squares, laid out as someone comes near one and taken up once nobody is, so what lies there costs the same however big the arena is
	- **Remembered:** a square keeps its places for as long as the arena stands, and what was picked up out of it doesn't come back
	- **Which, how many and by what** is the arena's own `Supplies` (`EnvironmentLibrary/Arenas`); an arena without any has none
]]
local Players = game:GetService("Players")

local Jloader = require("@game/ReplicatedStorage/JLoader")
local EnvironmentLibrary = require("@game/ReplicatedStorage/Libraries/EnvironmentLibrary")
local EnvironmentTypes = require("@game/ReplicatedStorage/Libraries/EnvironmentLibrary/Types")

local Config = require("./Config")
local Types = require("./Types")
local Spots = require("@self/Spots")

type Supplies = { [string]: EnvironmentTypes.Scattered }

local Scatter = {}

local SETTINGS = Config.Scatter
local FLAT = Vector3.new(1, 0, 1)
local KIND = "Supply"

local cells: { [Vector3]: Types.Cell } = {}
local standing: Instance? = nil

local function takeUp(cell: Types.Cell)
	for _, spot in cell.Spots do
		local lying = spot.Lying
		spot.Lying = nil

		if lying then
			lying:Destroy()
		end
	end
end

local function layOut(cell: Types.Cell)
	for _, spot in cell.Spots do
		if spot.Lying then continue end

		local lying = Jloader.GetService("PickupService"):Place(KIND, spot.Item, spot.Surface)
		if not lying then continue end

		spot.Lying = lying

		lying.Destroying:Once(function()
			if spot.Lying ~= lying then return end

			spot.Lying = nil

			local index = table.find(cell.Spots, spot)

			if index then
				table.remove(cell.Spots, index)
			end
		end)
	end
end

local function reset(map: Instance?)
	for _, cell in cells do
		takeUp(cell)
	end

	cells = {}
	standing = map
end

local function suppliesOf(map: string): Supplies?
	for _, name in EnvironmentLibrary.Arenas() do
		local arena = EnvironmentLibrary.Arena(name)
		if arena and arena.Map == map then return arena.Supplies end
	end

	return nil
end

local function bodies(): { Vector3 }
	local list: { Vector3 } = {}

	for _, player in Players:GetPlayers() do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")

		if root and root:IsA("BasePart") then
			table.insert(list, root.Position)
		end
	end

	return list
end

local function nearest(point: Vector3, from: { Vector3 }): number
	local least = math.huge

	for _, body in from do
		least = math.min(least, ((body - point) * FLAT).Magnitude)
	end

	return least
end

local function wanted(from: { Vector3 }): { { Key: Vector3, Middle: Vector3, Away: number } }
	local size = SETTINGS.Cell
	local reach = math.ceil(SETTINGS.Show / size)
	local seen: { [Vector3]: boolean } = {}
	local list = {}

	for _, body in from do
		local x, z = math.floor(body.X / size), math.floor(body.Z / size)

		for across = x - reach, x + reach do
			for along = z - reach, z + reach do
				local key = Vector3.new(across, 0, along)
				if seen[key] then continue end

				seen[key] = true

				local middle = Vector3.new((across + 0.5) * size, body.Y, (along + 0.5) * size)
				local away = nearest(middle, from)

				if away <= SETTINGS.Show then
					table.insert(list, { Key = key, Middle = middle, Away = away })
				end
			end
		end
	end

	table.sort(list, function(a, b): boolean
		return a.Away < b.Away
	end)

	return list
end

local function step()
	local maps = Jloader.GetService("MapService")
	local name: string? = maps:Current()
	local map: Instance? = if name then maps:Root(name) else nil

	if map ~= standing then
		reset(map)
	end

	local supplies = if name then suppliesOf(name) else nil
	if not map or not supplies then return end

	local from = bodies()

	for _, cell in cells do
		if nearest(cell.Middle, from) > SETTINGS.Hide then
			takeUp(cell)
		end
	end

	local made = 0

	for _, near in wanted(from) do
		local cell = cells[near.Key]

		if not cell then
			if made >= SETTINGS.Most then continue end

			made += 1
			cell = { Middle = near.Middle, Spots = Spots.In(map, near.Middle, supplies) }
			cells[near.Key] = cell
		end

		layOut(cell)
	end
end

function Scatter.Start()
	task.spawn(function()
		while true do
			local ran, problem = xpcall(step, debug.traceback)

			if not ran then
				warn(`[SupplyService] The arena's supplies failed to lay out:\n{problem}`)
			end

			task.wait(SETTINGS.Every)
		end
	end)
end

return Scatter
