local UserInputService = game:GetService("UserInputService")

local PlacementRules = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/PlacementRules")
local PlacementTypes = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/PlacementRules/Types")

local Config = require("./Config")

local Aim = {}

local CORNERS = { Vector2.new(1, 1), Vector2.new(1, -1), Vector2.new(-1, 1), Vector2.new(-1, -1) }

local function cameraYaw(camera: Camera): number
	local look = camera.CFrame.LookVector
	return math.atan2(-look.X, -look.Z)
end

local function settle(base: CFrame, yaw: number, footprint: PlacementTypes.Footprint, params: RaycastParams): CFrame
	local up = base.UpVector
	local half = footprint.Size / 2
	local reach = Config.Settle.Reach
	local points: { Vector3 } = {}

	for _, corner in CORNERS do
		local from = (base * CFrame.new(corner.X * half.X, reach, corner.Y * half.Z)).Position
		local hit = workspace:Raycast(from, -up * reach * 2, params)
		if not hit then return base end

		table.insert(points, hit.Position)
	end

	local normal = (points[1] - points[4]):Cross(points[2] - points[3])
	if normal.Magnitude < 1e-4 then return base end

	normal = normal.Unit

	if normal:Dot(up) < 0 then
		normal = -normal
	end

	if normal:Dot(up) < math.cos(math.rad(Config.Settle.MaxBend)) then return base end

	local centre = (points[1] + points[2] + points[3] + points[4]) / 4
	local point = base.Position - normal * (base.Position - centre):Dot(normal)

	return PlacementRules.Base(point, normal, yaw)
end

function Aim.Target(spec: PlacementTypes.Spec, footprint: PlacementTypes.Footprint, turn: number, ignored: { Instance }): CFrame?
	local camera = workspace.CurrentCamera
	if not camera then return nil end

	local mouse = UserInputService:GetMouseLocation()
	local ray = camera:ViewportPointToRay(mouse.X, mouse.Y)
	local params = PlacementRules.Surface(ignored)
	local hit = workspace:Raycast(ray.Origin, ray.Direction * Config.Reach, params)
	if not hit then return nil end

	local yaw = cameraYaw(camera) + math.rad(spec.Facing) + turn
	local base = PlacementRules.Base(hit.Position, hit.Normal, yaw)

	return settle(base, yaw, footprint, params)
end

return Aim
