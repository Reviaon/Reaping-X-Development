local ServerStorage = game:GetService("ServerStorage")

local Jloader = require("@game/ReplicatedStorage/JLoader")

local Config = require("@self/Config")
local Types = require("@self/Types")
local Anchor = require("@self/Build/Anchor")
local Budget = require("@self/Build/Budget")
local Chunks = require("@self/Build/Chunks")
local Lineup = require("@self/Stands/Lineup")
local Platforms = require("@self/Stands/Platforms")

local MapService = Jloader.CreateService({ Name = script.Name })

MapService.Anchored = Jloader.GlobalFunctions.Signal.new()
MapService.Progress = Jloader.GlobalFunctions.Signal.new()
MapService.Built = Jloader.GlobalFunctions.Signal.new()
MapService.Reused = Jloader.GlobalFunctions.Signal.new()

local requests = Instance.new("BindableEvent")
local builds: { Types.Build } = {}
local current: string? = nil
local pending: string? = nil
local generation = 0

local function find(root: Instance, path: { string }): Instance?
	local found: Instance? = root

	for _, segment in path do
		found = found and found:FindFirstChild(segment)
	end

	return found
end

local function shell(from: Instance, parent: Instance): Instance
	local folder = Instance.new("Folder")
	folder.Name = from.Name

	for key, value in from:GetAttributes() do
		folder:SetAttribute(key, value)
	end

	for _, tag in from:GetTags() do
		folder:AddTag(tag)
	end

	folder.Parent = parent

	return folder
end

local function retire(keep: Types.Build?)
	local old: { Types.Build } = {}

	for index = #builds, 1, -1 do
		if builds[index] ~= keep then
			table.insert(old, table.remove(builds, index) :: Types.Build)
		end
	end

	for _, build in old do
		for index = #build.Clones, 1, -1 do
			build.Clones[index]:Destroy()
			Budget.Spend()
		end

		build.Root:Destroy()
	end
end

local function run(name: string?)
	generation += 1
	current = nil
	pending = name
	workspace:SetAttribute(Config.LoadedAttribute, nil)
	Budget.Reset()

	local mine = generation
	local source = find(ServerStorage, Config.Source)
	local map = source and name and source:FindFirstChild(name)
	local target = find(workspace, Config.Target)

	if not source or not map or not target then
		pending = nil
		retire(nil)
		return
	end

	local started = os.clock()
	local plan: Types.Plan = Chunks.Plan(map)
	local offset = Anchor.Offset(map, source:FindFirstChild(Config.Slot))
	local build: Types.Build = { Name = map.Name, Root = shell(map, target), Clones = {} }
	local mirror: { [Instance]: Instance } = { [map] = build.Root }
	local done = 0

	table.insert(builds, build)

	for _, folder in plan.Folders do
		mirror[folder] = shell(folder, mirror[folder.Parent :: Instance])
	end

	local function place(units: { Types.Unit }): boolean
		for _, unit in units do
			if generation ~= mine then return false end

			local clone = unit.Instance:Clone()

			if clone then
				Anchor.Move(clone, offset)
				clone.Parent = mirror[unit.Parent]
				table.insert(build.Clones, clone)
			end

			done += unit.Weight
			Budget.Spend()
		end

		MapService.Progress:Fire(map.Name, done / math.max(plan.Total, 1))

		return generation == mine
	end

	if not place(plan.First) then return end

	retire(build)

	if generation ~= mine then return end

	MapService.Anchored:Fire(map.Name, Platforms.Stands(build.Root))

	if not place(plan.Loose) then return end

	for _, cell in plan.Cells do
		if not place(cell) then return end
	end

	current = map.Name
	pending = nil
	workspace:SetAttribute(Config.LoadedAttribute, map.Name)
	MapService.Built:Fire(map.Name)

	local steps, worst = Budget.Report()

	print(("[MapService]: Built %s (%d instances, %d cells) in %.2fs over %d frames, slowest %.0f ms"):format(
		map.Name, plan.Total, #plan.Cells, os.clock() - started, steps, worst * 1000))
end

function MapService:Current(): string?
	return current
end

function MapService:Has(name: string): boolean
	return current == name or pending == name
end

function MapService:Root(name: string): Instance?
	for index = #builds, 1, -1 do
		if builds[index].Name == name then
			return builds[index].Root
		end
	end

	return nil
end

function MapService:Stands(): { Types.Stand }
	for _, build in builds do
		if build.Name == current then
			return Platforms.Stands(build.Root)
		end
	end

	return {}
end

function MapService:Lineup(stands: { Types.Stand }): Types.Lineup
	return Lineup.new(stands)
end

function MapService:Problem(name: string): string?
	local source = find(ServerStorage, Config.Source)
	local map = source and source:FindFirstChild(name)

	if not map then
		return `no map "{name}" under ServerStorage.{table.concat(Config.Source, ".")}`
	elseif not Anchor.Anchor(map) then
		return `"{name}" has no {table.concat(Config.Anchor, ".")} to build it around`
	end

	return nil
end

function MapService:Build(name: string): boolean
	local problem = self:Problem(name)

	if problem then
		warn(`[MapService] {problem}`)
		return false
	end

	if pending == name then return true end

	if current == name then
		self.Reused:Fire(name, self:Stands())
		return true
	end

	requests:Fire(name)

	return true
end

function MapService:Clear()
	requests:Fire(nil)
end

function MapService:Init()
	requests.Event:Connect(run)
end

return MapService
