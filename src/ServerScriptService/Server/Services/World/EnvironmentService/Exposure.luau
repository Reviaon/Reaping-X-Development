local Jloader = require("@game/ReplicatedStorage/JLoader")
local EnvironmentLibrary = require("@game/ReplicatedStorage/Libraries/EnvironmentLibrary")

local Config = require("./Config")
local Weather = require("./Weather")

local Exposure = {}

local function find(path: { string }): Instance?
	local found: Instance? = workspace

	for _, segment in path do
		found = found and found:FindFirstChild(segment)
	end

	return found
end

function Exposure.Params(): RaycastParams
	local include: { Instance } = { workspace.Terrain }
	local map = find(Config.Shelter)

	if map then
		table.insert(include, map)
	end

	local made = RaycastParams.new()
	made.FilterType = Enum.RaycastFilterType.Include
	made.FilterDescendantsInstances = include
	made.RespectCanCollide = true

	return made
end

function Exposure.Open(character: Model, rays: RaycastParams): boolean
	local head = character:FindFirstChild("Head") or character:FindFirstChild("HumanoidRootPart")
	if not head or not head:IsA("BasePart") then return false end

	return workspace:Raycast(head.Position, Vector3.new(0, Config.ShelterReach, 0), rays) == nil
end

function Exposure.Covered(point: Vector3): boolean
	return workspace:Raycast(point, Vector3.new(0, Config.ShelterReach, 0), Exposure.Params()) ~= nil
end

local function sweep(body: string)
	local live = find(Config.Live)
	local rays = Exposure.Params()
	local Statuses = Jloader.GlobalFunctions.StatusService

	for _, character in if live then live:GetChildren() else {} do
		local humanoid = character:FindFirstChildOfClass("Humanoid")

		if character:IsA("Model") and humanoid and humanoid.Health > 0 and Exposure.Open(character, rays) then
			Statuses:SetStatus(character, EnvironmentLibrary.Attributes.Weathered, body, Config.Linger, Config.StatusSource)
		end
	end
end

function Exposure.Run()
	while true do
		local entry = Weather.Entry()

		if entry and entry.Body then
			sweep(entry.Body)
		end

		task.wait(Config.ExposurePoll)
	end
end

return Exposure
