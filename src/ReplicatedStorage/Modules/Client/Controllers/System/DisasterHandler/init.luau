--[[@
	**DisasterHandler**: draws the disaster in the arena on this client (`DisasterService` plans it on the server)
	- **Kinds** (`Kinds/<Kind>`): found by the plan's name. `Step` draws it as it is now, `End` takes it away; a new one is a new module here
	- Everything is worked out from the plan's server times (`GlobalFunctions.World.Disaster`), so whoever joins half way through sees the same thing
]]
local Jloader = require("@game/ReplicatedStorage/JLoader")
local Disaster = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Disaster")

local Types = require("@self/Types")

local DisasterHandler = Jloader.CreateHandler({ Name = script.Name })

local POLL = 0.1

local kinds: { [string]: Types.Kind | false } = {}
local started = false

local function kindOf(name: string): Types.Kind?
	if kinds[name] == nil then
		local module = script.Kinds:FindFirstChild(name)
		local loaded, kind = false, nil

		if module then
			loaded, kind = pcall(require, module)
		end

		if not loaded then
			warn(`[DisasterHandler] Kind "{name}" failed to load: {kind}`)
		end

		kinds[name] = if loaded then kind :: any else false
	end

	return kinds[name] or nil
end

local function run()
	local shown: Types.Kind? = nil
	local elapsed = POLL

	while true do
		local plan, definition = Disaster.Current()
		local kind = if plan then kindOf(plan.Kind) else nil

		if shown and shown ~= kind then
			shown.End()
		end

		shown = kind

		if kind and plan and definition then
			kind.Step(plan, definition, elapsed)
		end

		elapsed = task.wait(POLL)
	end
end

function DisasterHandler:Load()
	if started then return end
	started = true

	task.spawn(run)
end

return DisasterHandler
