local Jloader = require("@game/ReplicatedStorage/JLoader")

local Rays = {}

local ground = RaycastParams.new()
ground.FilterType = Enum.RaycastFilterType.Exclude
ground.RespectCanCollide = true

local seats = RaycastParams.new()
seats.FilterType = Enum.RaycastFilterType.Exclude

local solids = OverlapParams.new()
solids.FilterType = Enum.RaycastFilterType.Exclude
solids.RespectCanCollide = true
solids.MaxParts = 48

function Rays.Ignore(list: { Instance })
	ground.FilterDescendantsInstances = list
	seats.FilterDescendantsInstances = list
	solids.FilterDescendantsInstances = list
end

function Rays.Solids(at: Vector3, radius: number): { BasePart }
	return workspace:GetPartBoundsInRadius(at, radius, solids)
end

function Rays.Ground(def: any, x: number, z: number, from: number): number?
	local top = from + def.GroundHeight
	local hit = workspace:Raycast(Vector3.new(x, top, z), Vector3.new(0, -(def.GroundHeight + def.GroundDepth), 0), ground)
	if not hit then return nil end

	local surface, _, depth = Jloader.GlobalFunctions.Water.At(hit.Position, 0)

	return if surface and depth and depth >= 0 then surface else hit.Position.Y
end

function Rays.Seat(def: any, from: Vector3, direction: Vector3): RaycastResult?
	local hit = workspace:Raycast(from, direction, seats)
	if not hit or hit.Instance == workspace.Terrain or not hit.Instance:IsA("BasePart") then return nil end

	for _, name in def.Perch.Ground do
		if hit.Instance:FindFirstAncestor(name) then return nil end
	end

	return hit
end

return Rays
