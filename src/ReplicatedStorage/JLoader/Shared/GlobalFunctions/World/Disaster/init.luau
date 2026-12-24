--[[@
	**Disaster**: the disaster in the arena, read the same way by the server and every client
	- **The plan** is written to Workspace attributes by `DisasterService` (server) once, in server times; nothing ticks over the network
	- **`Due`** is how many seconds until it reaches a point: negative once it has, nil where it never will
	- **`Over`** is whether it is on top of a point now
	- **`Away`** is the way out from a point
	- **How it moves** is `Sweep`; which kinds there are, and their numbers, is `EnvironmentLibrary/Disasters`
]]
local EnvironmentLibrary = require("@game/ReplicatedStorage/Libraries/EnvironmentLibrary")

local Config = require("@self/Config")
local Sweep = require("@self/Sweep")
local Types = require("@self/Types")

export type Plan = Types.Plan
export type Definition = Types.Definition

local Disaster = { Config = Config, Sweep = Sweep }

local kept: Types.Plan? = nil
local keptAt = -math.huge

local function read(): Types.Plan?
	local values: { [string]: any } = {}

	for key, name in Config.Attributes :: any do
		local value = workspace:GetAttribute(name)
		if value == nil then return nil end

		values[key] = value
	end

	return values :: any
end

function Disaster.Plan(): Types.Plan?
	local now = os.clock()

	if now - keptAt >= Config.Fresh then
		kept, keptAt = read(), now
	end

	return kept
end

function Disaster.Current(): (Types.Plan?, Types.Definition?)
	local plan = Disaster.Plan()
	local definition = if plan then EnvironmentLibrary.Disaster(plan.Kind) else nil
	if not plan or not definition then return nil, nil end

	return plan, definition
end

function Disaster.Due(point: Vector3, now: number?): number?
	local plan, definition = Disaster.Current()
	if not plan or not definition then return nil end

	local at = Sweep.Arrives(plan, definition, point.X, point.Z)

	return at and at - (now or workspace:GetServerTimeNow())
end

function Disaster.Over(point: Vector3): boolean
	local _, definition = Disaster.Current()
	local due = Disaster.Due(point)

	return definition ~= nil and due ~= nil and due <= 0 and due > -definition.Last
end

function Disaster.Away(point: Vector3): Vector3?
	local plan, definition = Disaster.Current()
	return if plan and definition then Sweep.Away(plan, definition, point) else nil
end

return Disaster
