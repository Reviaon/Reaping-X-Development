local Config = require("./Config")
local Types = require("./Types")

type State = Types.State
type Reason = Types.Reason

local Motion = {}

local function flat(vector: Vector3): Vector3
	return Vector3.new(vector.X, 0, vector.Z)
end

local function unitOr(vector: Vector3, fallback: Vector3): Vector3
	return if vector.Magnitude > 1e-3 then vector.Unit else fallback
end

local function turnToward(from: Vector3, to: Vector3, maxAngle: number): Vector3
	local angle = math.acos(math.clamp(from:Dot(to), -1, 1))
	if angle <= maxAngle or angle < 1e-4 then return to end

	local axis = unitOr(from:Cross(to), Vector3.yAxis)

	return unitOr(flat(CFrame.fromAxisAngle(axis, maxAngle):VectorToWorldSpace(from)), to)
end

local function frictionOf(hit: RaycastResult): number
	return Config.Materials[hit.Material.Name] or Config.Materials.Default
end

function Motion.Params(character: Model): RaycastParams
	local ignore: { Instance } = { character }
	local world = workspace:FindFirstChild("World")
	local visuals = world and world:FindFirstChild(Config.Visuals)

	if visuals then
		table.insert(ignore, visuals)
	end

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignore
	params.IgnoreWater = false
	params.RespectCanCollide = true

	return params
end

function Motion.Probe(state: State): RaycastResult?
	return workspace:Raycast(state.root.Position, Vector3.new(0, -Config.ProbeDepth, 0), state.params)
end

function Motion.Flat(vector: Vector3): Vector3
	return flat(vector)
end

function Motion.UnitOr(vector: Vector3, fallback: Vector3): Vector3
	return unitOr(vector, fallback)
end

local function steer(state: State, dt: number)
	local input = flat(state.humanoid.MoveDirection)
	if input.Magnitude < 0.1 then return end

	input = input.Unit

	if input:Dot(state.direction) < Config.BrakeDot then
		state.speed = math.max(state.speed - Config.Brake * dt, 0)
		return
	end

	local before = state.direction
	state.direction = turnToward(before, input, math.rad(Config.TurnRate) * dt)

	local turned = math.acos(math.clamp(before:Dot(state.direction), -1, 1))
	state.speed *= 1 - Config.TurnCost * turned / math.pi
end

local function wall(state: State, dt: number): boolean
	local reach = state.direction * (Config.WallProbe + state.speed * dt)
	local hit = workspace:Raycast(state.root.Position, reach, state.params)
	if not hit or hit.Normal.Y > 0.35 then return false end

	local normal = unitOr(flat(hit.Normal), Vector3.zero)
	if normal == Vector3.zero then return false end

	if -state.direction:Dot(normal) >= Config.WallHeadOn then return true end

	state.direction = unitOr(state.direction - normal * state.direction:Dot(normal), state.direction)
	state.speed *= Config.WallKeep

	return false
end

function Motion.Step(state: State, dt: number, hit: RaycastResult): Reason?
	if hit.Material == Enum.Material.Water then return "Water" end

	local normal = hit.Normal
	local slope = flat(normal)
	local pull = workspace.Gravity * Config.GravityScale * slope:Dot(state.direction)
	local friction = Config.Friction * frictionOf(hit) * normal.Y

	steer(state, dt)

	state.speed = math.clamp(state.speed + (pull - friction) * dt, 0, Config.MaxSpeed)

	if wall(state, dt) then return "Wall" end

	local elapsed = os.clock() - state.began

	if elapsed >= Config.MaxTime then return "Time" end
	if elapsed >= Config.MinTime and state.speed < Config.EndSpeed then return "Speed" end

	return nil
end

function Motion.Face(state: State, dt: number)
	local root = state.root
	local look = unitOr(flat(root.CFrame.LookVector), state.direction)
	local alpha = 1 - math.exp(-Config.FaceRate * dt)
	local target = unitOr(look:Lerp(state.direction, alpha), state.direction)

	root.CFrame = CFrame.lookAt(root.Position, root.Position + target)
end

return Motion
