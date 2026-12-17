local Jloader = require("@game/ReplicatedStorage/JLoader")

local Config = require("./Config")
local Run = require("./Run")

local Match = {}

local waiting: string? = nil
local started = 0

local function begin(service, arena: string)
	waiting = nil
	started += 1

	local mine = started

	task.delay(Config.Delay, function()
		if started ~= mine then return end

		Run.Event(arena, Config.Start)
		service.Started:Fire(arena)
	end)
end

function Match.Start(service, arena: string)
	local entry = Jloader.GetService("EnvironmentService"):ArenaOf(arena)
	if not entry or not entry.Map then return end

	if Jloader.GetService("MapService"):Current() == entry.Map then
		begin(service, arena)
	else
		waiting = arena
	end
end

function Match.Follow(service)
	local EnvironmentService = Jloader.GetService("EnvironmentService")

	Jloader.GetService("MapService").Built:Connect(function(map: string)
		local arena = waiting
		local entry = arena and EnvironmentService:ArenaOf(arena)

		if arena and entry and entry.Map == map then
			begin(service, arena)
		end
	end)

	EnvironmentService.ArenaChanged:Connect(function(name: string)
		if waiting and waiting ~= name then
			waiting = nil
		end
	end)
end

return Match
