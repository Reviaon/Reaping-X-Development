local Config = require("./Config")
local Types = require("./Types")

local Neck = {}

local function motor(parent: Instance?, name: string): Motor6D?
	local found = parent and parent:FindFirstChild(name)
	return if found and found:IsA("Motor6D") then found else nil
end

function Neck.Find(character: Model): Types.Head?
	local root = character:FindFirstChild("HumanoidRootPart")
	local joint = motor(character:FindFirstChild(Config.Host), Config.Joint)
	local rootJoint = motor(root, "RootJoint")
	if not root or not root:IsA("BasePart") or not joint or not rootJoint then return nil end

	return {
		Joint = joint,
		RootJoint = rootJoint,
		Root = root,
		Yaw = 0,
		Pitch = 0,
		Weight = 0,
	}
end

function Neck.Valid(head: Types.Head, character: Model): boolean
	return head.Joint.Parent ~= nil and head.Joint:IsDescendantOf(character) and head.Root.Parent == character
end

function Neck.FromLook(root: BasePart, look: Vector2): Vector3
	return root.CFrame:VectorToWorldSpace(
		(CFrame.Angles(0, math.rad(look.X), 0) * CFrame.Angles(math.rad(look.Y), 0, 0)).LookVector
	)
end

local function angles(look: Vector3): (number, number)
	return math.atan2(-look.X, -look.Z), math.asin(math.clamp(look.Y, -1, 1))
end

local function animated(head: Types.Head, base: CFrame): (number, number)
	local joint = head.Joint
	return angles((joint.C0 * base * joint.C1:Inverse()).LookVector)
end

local function target(head: Types.Head, direction: Vector3): (number?, number?)
	local rootJoint = head.RootJoint
	local torso = head.Root.CFrame * rootJoint.C0 * rootJoint.Transform * rootJoint.C1:Inverse()
	local yaw, pitch = angles(torso:VectorToObjectSpace(direction.Unit))
	if math.abs(yaw) > math.rad(Config.BackYaw) then return nil, nil end

	local maxYaw = math.rad(Config.MaxYaw)
	return math.clamp(yaw, -maxYaw, maxYaw), math.clamp(pitch, -math.rad(Config.MaxDown), math.rad(Config.MaxUp))
end

function Neck.Step(head: Types.Head, direction: Vector3?, dt: number)
	local joint = head.Joint
	local base = if head.Written and joint.Transform == head.Written then head.Base :: CFrame else joint.Transform
	local on = direction ~= nil and direction.Magnitude > 1e-3

	local fade = 1 - math.exp(-Config.FadeRate * dt)
	head.Weight += ((if on then 1 else 0) - head.Weight) * fade

	if not on and head.Weight < 1e-3 then
		if head.Written then
			joint.Transform = base
		end

		head.Written, head.Base, head.Weight = nil, nil, 0
		return
	end

	local animYaw, animPitch = animated(head, base)
	local goalYaw, goalPitch = animYaw, animPitch

	if on then
		local yaw, pitch = target(head, direction :: Vector3)
		goalYaw, goalPitch = yaw or animYaw, pitch or animPitch
	end

	if not head.Written then
		head.Yaw, head.Pitch = animYaw, animPitch
	end

	local follow = 1 - math.exp(-Config.Rate * dt)
	head.Yaw += (goalYaw - head.Yaw) * follow
	head.Pitch += (goalPitch - head.Pitch) * follow

	local turn = CFrame.Angles(0, head.Yaw, 0) * CFrame.Angles(head.Pitch, 0, 0)
		* CFrame.Angles(-animPitch, 0, 0) * CFrame.Angles(0, -animYaw, 0)
	local seat = joint.C0.Rotation
	local written = seat:Inverse() * CFrame.identity:Lerp(turn, head.Weight) * seat * base

	joint.Transform = written
	head.Written, head.Base = written, base
end

return Neck
