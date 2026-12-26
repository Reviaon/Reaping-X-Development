local Config = require("./Config")
local Peek = require("./Peek")
local Types = require("./Types")

type Body = Types.Body

local Body = {}

local FLAT = Vector3.new(1, 0, 1)

local function follow(rate: number, dt: number): number
	return 1 - math.exp(-rate * dt)
end

local function spring(position: number, speed: number, target: number, dt: number): (number, number)
	local omega = Config.Frequency * 2 * math.pi
	local step = math.min(dt, 1 / 30)

	speed += (omega * omega * (target - position) - 2 * Config.Damper * omega * speed) * step

	return position + speed * step, speed
end

function Body.Of(character: Model): Body?
	local root = character:FindFirstChild("HumanoidRootPart")
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local joint = root and root:FindFirstChild(Config.Joint)

	if not root or not root:IsA("BasePart") or not humanoid or not joint or not joint:IsA("Motor6D") then return nil end

	return {
		Character = character,
		Root = root,
		Humanoid = humanoid,
		Joint = joint,
		Rest = joint.C0,
		Position = root.Position,
		Velocity = Vector3.zero,
		Accel = Vector3.zero,
		Pitch = 0,
		PitchSpeed = 0,
		Side = 0,
		SideSpeed = 0,
		Turn = 0,
		Rested = true,
		Peek = 0,
		Hips = Peek.Hips(character:FindFirstChild("Torso")),
		Direction = nil,
	}
end

function Body.Valid(body: Body): boolean
	return body.Joint.Parent ~= nil and body.Root.Parent == body.Character and body.Character.Parent ~= nil
end

function Body.Clear(body: Body)
	body.Position = body.Root.Position
	body.Velocity = Vector3.zero
	body.Accel = Vector3.zero
	body.Pitch, body.PitchSpeed = 0, 0
	body.Side, body.SideSpeed = 0, 0
	body.Turn = 0
	Peek.Clear(body)

	if not body.Rested then
		body.Rested = true
		body.Joint.C0 = body.Rest
	end
end

--@ `simulated` bodies are moved by this client, so their own speed is exact. Read off their places it isn't: on uneven frames a steady run looks like bursts, and the lean shakes and shrinks with it
function Body.Measure(body: Body, dt: number, simulated: boolean?)
	local position = body.Root.Position
	local travelled = (position - body.Position) * FLAT
	body.Position = position

	if travelled.Magnitude > Config.TeleportDistance then
		body.Velocity = Vector3.zero
		body.Accel = Vector3.zero
		return
	end

	local step = math.max(dt, 1e-4)
	local velocity = if simulated then body.Root.AssemblyLinearVelocity * FLAT else travelled / step

	body.Accel = body.Accel:Lerp((velocity - body.Velocity) / step, follow(Config.AccelRate, dt))
	body.Velocity = velocity
end

local function targets(body: Body): (number, number)
	local frame = body.Root.CFrame
	local heading = frame:VectorToObjectSpace(body.Velocity) / Config.FullSpeed
	local push = frame:VectorToObjectSpace(body.Accel) / Config.FullAccel
	local cruise, shove, limit = Config.Cruise, Config.Push, Config.Limit

	local ahead, shoved = math.clamp(-heading.Z, -1, 1), math.clamp(-push.Z, -1, 1)
	local pitch = -ahead * (if ahead > 0 then cruise.Forward else cruise.Back)
		- shoved * (if shoved > 0 then shove.Forward else shove.Back)
	local side = -math.clamp(heading.X, -1, 1) * cruise.Side - math.clamp(push.X, -1, 1) * shove.Side

	return math.clamp(pitch, -limit.Forward, limit.Back), math.clamp(side, -limit.Side, limit.Side)
end

--@ How far this body leans out, or none while something else has it
function Body.Peeking(body: Body, share: unknown): number
	if typeof(share) ~= "number" then return 0 end

	for _, status in Config.Peek.Snap do
		if body.Character:GetAttribute(status) == true then return 0 end
	end

	return share
end

function Body.Lean(body: Body, dt: number, upright: boolean, turn: number, peek: number)
	local pitch, side = 0, 0

	if upright then
		turn = 0
	else
		pitch, side = targets(body)
	end

	body.Pitch, body.PitchSpeed = spring(body.Pitch, body.PitchSpeed, pitch, dt)
	body.Side, body.SideSpeed = spring(body.Side, body.SideSpeed, side, dt)
	body.Turn += (turn - body.Turn) * follow(Config.TurnRate, dt)

	local epsilon = Config.RestEpsilon
	local settled = pitch == 0 and side == 0 and turn == 0 and peek == 0
		and math.abs(body.Pitch) < epsilon
		and math.abs(body.Side) < epsilon
		and math.abs(body.Turn) < epsilon
		and math.abs(body.PitchSpeed) + math.abs(body.SideSpeed) < epsilon * 10

	if settled then
		if not body.Rested then
			body.Rested = true
			body.Pitch, body.PitchSpeed, body.Side, body.SideSpeed, body.Turn = 0, 0, 0, 0, 0
			Peek.Clear(body)
			body.Joint.C0 = body.Rest
		end

		return
	end

	body.Rested = false
	body.Joint.C0 = Peek.Pose(body, CFrame.Angles(body.Pitch, 0, body.Side) * CFrame.Angles(0, body.Turn, 0) * body.Rest, peek)
end

return Body
