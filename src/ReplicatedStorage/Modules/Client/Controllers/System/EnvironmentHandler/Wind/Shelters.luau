local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Jloader = require(ReplicatedStorage:WaitForChild("JLoader"))

local EnvironmentLibrary = require("@game/ReplicatedStorage/Libraries/EnvironmentLibrary")
local FrontTypes = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/WindFronts/Types")

local Config = require("./Config")
local Probe = require("./Probe")

local Shelters = {}

local found: { [string]: FrontTypes.Shelter } = {}
local arena: string? = nil
local wait = 0

local function look(name: string)
	local entry = EnvironmentLibrary.Arena(name)
	local ground = Probe.Under(Config.Ground)
	local map = entry and entry.Map and ground and ground:FindFirstChild(entry.Map)
	if not entry or not entry.Shelters or not map then return end

	local list = {}

	for key, shelter in entry.Shelters do
		local part = if found[key] then nil else Probe.Under(shelter.Path, map)

		if part and part:IsA("BasePart") then
			found[key] = {
				Position = part.Position,
				Radius = math.min(part.Size.X, part.Size.Z) / 2,
				Share = shelter.Share,
				Without = shelter.Without or {},
			}
		end

		table.insert(list, found[key])
	end

	Jloader.GlobalFunctions.WindFronts.Shelter(list)
end

function Shelters.Step(name: string?, delta: number)
	wait -= delta

	if name ~= arena then
		arena = name
		wait = 0
		table.clear(found)
		Jloader.GlobalFunctions.WindFronts.Shelter({})
	end

	if wait > 0 or not name then return end

	wait = Config.Shelters
	look(name)
end

function Shelters.Bars(kind: string, at: Vector3): boolean
	for _, shelter in found do
		local out = Vector3.new(at.X - shelter.Position.X, 0, at.Z - shelter.Position.Z).Magnitude

		if out < shelter.Radius and table.find(shelter.Without, kind) then return true end
	end

	return false
end

return Shelters
