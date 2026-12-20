local RunService = game:GetService("RunService")

local Config = require("./Config")
local Types = require("./Types")

local Reach = {}

local reaching: { [Model]: Types.Reaching } = {}

local function smooth(value: number): number
	local x = math.clamp(value, 0, 1)
	return x * x * (3 - 2 * x)
end

local function weightAt(age: number): number
	local reach = Config.Reach

	if age < reach.Full then
		return reach.Weight * smooth((age - reach.From) / (reach.Full - reach.From))
	elseif age < reach.Hold then
		return reach.Weight
	end

	return reach.Weight * (1 - smooth((age - reach.Hold) / (reach.Gone - reach.Hold)))
end

local function aim(entry: Types.Reaching, weight: number)
	local joint = entry.Joint
	local torso = joint.Part0
	if not torso or weight <= 0 then return end

	local pivot = (torso.CFrame * joint.C0).Position
	local toward = torso.CFrame:VectorToObjectSpace(entry.Target - pivot)
	if toward.Magnitude < 1e-3 then return end

	local flat = math.sqrt(toward.X * toward.X + toward.Z * toward.Z)
	local yaw = math.min(math.atan2(-toward.X, -toward.Z), math.rad(Config.Reach.Across))
	local within = Vector3.new(-math.sin(yaw) * flat, toward.Y, -math.cos(yaw) * flat)

	local reach = joint.C0:VectorToObjectSpace(Config.Reach.Aim)
	local turn = CFrame.fromRotationBetweenVectors(reach.Unit, joint.C0:VectorToObjectSpace(within).Unit)

	joint.Transform = CFrame.identity:Lerp(turn, weight) * joint.Transform
end

function Reach.Start(character: Model, point: Vector3)
	local settings = Config.Reach
	local torso = character:FindFirstChild(settings.Torso)
	local joint = torso and torso:FindFirstChild(settings.Joint)

	if not joint or not joint:IsA("Motor6D") then return end

	reaching[character] = { Joint = joint, Target = point, Started = os.clock() }
end

function Reach.Run()
	RunService.PreSimulation:Connect(function()
		if not next(reaching) then return end

		local now = os.clock()

		for character, entry in reaching do
			local age = now - entry.Started

			if age >= Config.Reach.Gone or not entry.Joint.Parent or not character.Parent then
				reaching[character] = nil
			else
				aim(entry, weightAt(age))
			end
		end
	end)
end

return Reach
