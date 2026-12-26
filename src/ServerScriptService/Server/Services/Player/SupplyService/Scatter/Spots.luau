--[[@
	**Spots**: where a square's supplies lie
	- **By what they come from:** each kind names the map's parts it is found by (`Near`: rocks by the big stones, sticks under the trees), and lies on the ground a few studs off one
	- **Nothing to find it by, nothing laid:** open ground stays bare, but for a small share laid anywhere (`Loose`)
	- **On the map's own ground only,** level and dry, and never up on what it lies by
]]
local EnvironmentTypes = require("@game/ReplicatedStorage/Libraries/EnvironmentLibrary/Types")
local Water = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Water")

local Config = require("../Config")
local Types = require("../Types")

local Spots = {}

local SETTINGS = Config.Scatter

local random = Random.new()

local function round(): Vector3
	local angle = random:NextNumber(0, 2 * math.pi)
	return Vector3.new(math.cos(angle), 0, math.sin(angle))
end

local function ground(from: Vector3, rays: RaycastParams, sources: { [string]: boolean }): CFrame?
	local result = workspace:Raycast(from, Vector3.yAxis * -SETTINGS.Depth, rays)
	if not result or result.Normal.Y < SETTINGS.Level or sources[result.Instance.Name] then return nil end
	if Water.Submerged(result.Position + Vector3.yAxis * 0.5) then return nil end

	local across = round():Cross(result.Normal)

	return CFrame.lookAlong(result.Position, if across.Magnitude > 1e-3 then across.Unit else Vector3.xAxis, result.Normal)
end

local function beside(part: BasePart, reach: NumberRange, rays: RaycastParams, sources: { [string]: boolean }): CFrame?
	local out = math.min(part.Size.X, part.Size.Y, part.Size.Z) / 2 + random:NextNumber(reach.Min, reach.Max)
	return ground(part.Position + round() * out + Vector3.yAxis * SETTINGS.Over, rays, sources)
end

local function loose(middle: Vector3, height: number, rays: RaycastParams, sources: { [string]: boolean }): CFrame?
	local half = SETTINGS.Cell / 2
	local from = Vector3.new(middle.X + random:NextNumber(-half, half), height, middle.Z + random:NextNumber(-half, half))

	return ground(from + Vector3.yAxis * SETTINGS.Over, rays, sources)
end

local function gather(map: Instance, middle: Vector3, names: { [string]: boolean }): { [string]: { BasePart } }
	local overlap = OverlapParams.new()
	overlap.FilterType = Enum.RaycastFilterType.Include
	overlap.FilterDescendantsInstances = { map }

	local found: { [string]: { BasePart } } = {}

	for _, part in workspace:GetPartBoundsInBox(CFrame.new(middle), Vector3.new(SETTINGS.Cell, SETTINGS.Tall, SETTINGS.Cell), overlap) do
		if not names[part.Name] then continue end

		local list = found[part.Name] or {}
		found[part.Name] = list
		table.insert(list, part)
	end

	return found
end

function Spots.In(map: Instance, middle: Vector3, supplies: { [string]: EnvironmentTypes.Scattered }): { Types.Spot }
	local sources: { [string]: boolean } = {}

	for _, scattered in supplies do
		for _, name in scattered.Near do
			sources[name] = true
		end
	end

	local rays = RaycastParams.new()
	rays.FilterType = Enum.RaycastFilterType.Include
	rays.FilterDescendantsInstances = { map }
	rays.RespectCanCollide = true

	local found = gather(map, middle, sources)
	local spots: { Types.Spot } = {}

	for item, scattered in supplies do
		local by: { BasePart } = {}

		for _, name in scattered.Near do
			table.move(found[name] or {}, 1, #(found[name] or {}), #by + 1, by)
		end

		for _ = 1, random:NextInteger(scattered.Each.Min, scattered.Each.Max) do
			local anywhere = random:NextNumber() < scattered.Loose
			if not anywhere and #by == 0 then continue end

			for _ = 1, SETTINGS.Tries do
				local surface = if anywhere
					then loose(middle, middle.Y, rays, sources)
					else beside(by[random:NextInteger(1, #by)], scattered.Reach, rays, sources)

				if surface then
					table.insert(spots, { Item = item, Surface = surface })
					break
				end
			end
		end
	end

	return spots
end

return Spots
