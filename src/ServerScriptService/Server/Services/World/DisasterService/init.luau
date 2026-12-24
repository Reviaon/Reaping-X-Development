--[[@
	**DisasterService**: disasters that strike one sector of an arena's clock at a time
	- **Listed per arena** (`EnvironmentLibrary/Arenas/<Arena>.Disasters`): its zones, which kinds, how often; an arena without it has none
	- **Kinds** are found by name: numbers in `EnvironmentLibrary/Disasters/<Kind>`, what it does here in `Kinds/<Kind>`, what it looks like in the client's `DisasterHandler/Kinds/<Kind>`. A new one is those three modules, with no change to this service
	- **`Clock`** runs from the start of a match (`FeatureService.Started`) until another arena or map is set, or `Close`
	- **The plan** (`Plan`) is written once per disaster to Workspace (`GlobalFunctions.World.Disaster`) in server times. Clients draw from it, and mobs run from it (`Brain/Branches/Shared/Evacuate`)
	- **`Strike(kind, sector?)`** plans one now: it starts behind the outermost tribute there, inside the border, and stops short of the start area. **`Halt`** ends it early, as rain does to a `Dry` one
	- `Struck` fires with each plan and `Settled` when it is over
]]
local Jloader = require("@game/ReplicatedStorage/JLoader")
local Border = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Border")
local Disaster = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Disaster")
local EnvironmentLibrary = require("@game/ReplicatedStorage/Libraries/EnvironmentLibrary")
local EnvironmentTypes = require("@game/ReplicatedStorage/Libraries/EnvironmentLibrary/Types")

local Clock = require("@self/Clock")
local Config = require("@self/Config")
local Plan = require("@self/Plan")
local Registry = require("@self/Registry")
local Sectors = require("@self/Sectors")
local Types = require("@self/Types")

local DisasterService = Jloader.CreateService({
	Name = script.Name,
	Signals = { Basic = { "Struck", "Settled" } },
})

local random = Random.new()
local current: Types.Plan? = nil
local followed = false

local function arenaNow(): (string?, EnvironmentTypes.Disasters?, Instance?)
	local name = Jloader.GetService("EnvironmentService"):Arena()
	local arena = EnvironmentLibrary.Arena(name)
	local root = if arena and arena.Map then Jloader.GetService("MapService"):Root(arena.Map) else nil
	if not arena or not arena.Disasters or not root then return nil, nil, nil end

	return name, arena.Disasters, root
end

local function doused(): boolean
	local weather = EnvironmentLibrary.Weather(Jloader.GetService("EnvironmentService"):Weather())
	return weather ~= nil and weather.Douses ~= nil
end

local function edgeOf(sector: Types.Sector, settings: EnvironmentTypes.Disasters): number
	local gap = Border.Gap(sector.Centre)
	return if gap then math.min(settings.Edge, gap - Config.Shell) else settings.Edge
end

local function find(sectors: { Types.Sector }, name: string?): Types.Sector?
	if not name then return sectors[random:NextInteger(1, math.max(#sectors, 1))] end

	for _, sector in sectors do
		if sector.Name == name then return sector end
	end

	return nil
end

local function run(service, plan: Types.Plan, definition: Types.Definition, map: Instance)
	local kind = Registry.Find(plan.Kind)

	if kind and kind.Begin then
		task.spawn(kind.Begin, plan, definition, map)
	end

	while current == plan and map:IsDescendantOf(workspace) do
		local now = workspace:GetServerTimeNow()
		if now >= plan.Until + definition.Last + definition.Settle then break end

		if definition.Dry and now < plan.Until and doused() then
			Plan.Cut(plan, now)
		end

		if kind and kind.Step then
			kind.Step(plan, definition, now)
		end

		task.wait(Config.Poll)
	end

	if kind and kind.End and (current == plan or current == nil) then
		kind.End()
	end

	if current == plan then
		current = nil
		Plan.Clear()
	end

	service.Settled:Fire(plan)
end

function DisasterService:Current(): Types.Plan?
	return current
end

function DisasterService:Next(): (number?, string?)
	return Clock.Left(), Clock.Where(self)
end

function DisasterService:Sectors(): { Types.Sector }
	local _, settings, map = arenaNow()
	local folder = settings and map and map:FindFirstChild(settings.Zones)

	return if folder then Sectors.Read(folder) else {}
end

function DisasterService:SectorAt(point: Vector3): string?
	local sector = Sectors.At(self:Sectors(), point)
	return sector and sector.Name
end

function DisasterService:Strike(name: string, sectorName: string?): (boolean, string?)
	local definition = EnvironmentLibrary.Disaster(name)
	local arena, settings, map = arenaNow()
	if current then return false, `{current.Kind} is still going in {current.Sector}` end
	if not definition then return false, `no disaster "{name}" in EnvironmentLibrary.Disasters` end
	if not arena or not settings or not map then return false, "this arena has no disasters, or its map isn't built" end
	if definition.Dry and doused() then return false, `{name} can't start in this weather` end

	local sector = find(self:Sectors(), sectorName)
	if not sector then return false, `no sector "{sectorName or ""}"` end

	local people, farthest = Sectors.Tributes(sector, arena, settings.Refuge)
	local length, edge = definition.Length, edgeOf(sector, settings)
	if edge - settings.Refuge < length.Min then return false, "the border leaves it no room" end

	local from = math.clamp(if people > 0 then farthest + definition.Lead else Config.Empty, settings.Refuge + length.Min, edge)
	local to = math.max(settings.Refuge, from - length.Max)
	local now = workspace:GetServerTimeNow()
	local start = now + definition.Warn

	local plan: Types.Plan = {
		Kind = name,
		Sector = sector.Name,
		Centre = sector.Centre,
		Bearing = sector.Bearing,
		Half = sector.Half,
		From = from,
		To = to,
		Warn = now,
		Start = start,
		Until = start + Disaster.Sweep.Seconds(definition, from - to),
		Seed = random:NextInteger(1, 200) + 0.5,
	}

	current = plan
	Plan.Write(plan)
	self.Struck:Fire(plan)
	task.spawn(run, self, plan, definition, map)

	return true, nil
end

function DisasterService:Halt(): boolean
	if not current then return false end

	Plan.Cut(current, workspace:GetServerTimeNow())

	return true
end

function DisasterService:Open(arena: string): boolean
	local name, settings = arenaNow()
	if name ~= arena or not settings then return false end

	Clock.Start(self, arena, settings)

	return true
end

function DisasterService:Close()
	Clock.Stop()
	current = nil
	Plan.Clear()
end

function DisasterService:Init()
	if followed then return end
	followed = true

	Plan.Clear()

	Registry.Each(function(kind)
		if kind.Ready then
			kind.Ready()
		end
	end)

	local MapService = Jloader.GetService("MapService")

	local function fresh()
		self:Close()

		Registry.Each(function(kind)
			if kind.Restore then
				kind.Restore()
			end
		end)
	end

	Jloader.GetService("EnvironmentService").ArenaChanged:Connect(function()
		self:Close()
	end)

	MapService.Built:Connect(fresh)
	MapService.Reused:Connect(fresh)

	Jloader.GetService("FeatureService").Started:Connect(function(arena: string)
		self:Open(arena)
	end)
end

return DisasterService
