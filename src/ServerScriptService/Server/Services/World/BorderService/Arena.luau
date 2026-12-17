local Jloader = require("@game/ReplicatedStorage/JLoader") --@ test

local Config = require("./Config")

local Arena = {}

local wanted: string? = nil
local raised = false

local function mapOf(name: string): (string?, number?)
	local arena = Jloader.GetService("EnvironmentService"):ArenaOf(name)
	if not arena or not arena.Map then return nil, nil end

	return arena.Map, if arena.Border then arena.Border.Radius else nil
end

local function centreOf(stands: { any }): Vector3?
	if #stands == 0 then return nil end

	local sum = Vector3.zero

	for _, stand in stands do
		sum += stand.Position
	end

	return sum / #stands + Vector3.new(0, Config.Lift, 0)
end

local function raise(service, stands: { any })
	local arena = wanted
	if not arena or raised then return end

	local _, radius = mapOf(arena)
	local centre = centreOf(stands)

	if radius and centre then
		raised = true
		service:Raise(centre, radius)
	end
end

function Arena.Establish(service, name: string)
	local MapService = Jloader.GetService("MapService")
	local map, radius = mapOf(name)

	wanted, raised = nil, false
	service:Lower()

	if not map or not radius then return end

	wanted = name

	if MapService:Current() == map then
		raise(service, MapService:Stands())
	end
end

function Arena.Close(service)
	if not wanted then return end

	wanted, raised = nil, false
	service:Lower()
end

function Arena.Follow(service)
	local MapService = Jloader.GetService("MapService")

	local function built(map: string, stands: { any }?)
		local arena = wanted
		if not arena or mapOf(arena) ~= map then return end

		raise(service, stands or MapService:Stands())
	end

	MapService.Anchored:Connect(built)
	MapService.Reused:Connect(built)
	MapService.Built:Connect(function(map: string)
		built(map, nil)
	end)

	Jloader.GetService("EnvironmentService").ArenaChanged:Connect(function(name: string)
		if wanted and wanted ~= name then
			Arena.Close(service)
		end
	end)
end

return Arena
