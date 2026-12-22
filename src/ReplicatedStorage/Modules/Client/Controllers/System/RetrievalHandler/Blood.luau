local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require("./Config")
local Types = require("./Types")

local Blood = {}

local made: { [string]: Attachment } = {}

local function emitters(source: Types.BloodSource): { ParticleEmitter }
	local found: Instance? = ReplicatedStorage

	for _, segment in Config.Turret.Blood.Effects do
		found = found and found:FindFirstChild(segment)
	end

	local effect = found and found:FindFirstChild(source.Effect)
	local list = {}

	for _, emitter in if effect then effect:GetDescendants() else {} do
		if emitter:IsA("ParticleEmitter") and emitter.Name == source.Name then
			table.insert(list, emitter)
		end
	end

	return list
end

local function burst(): Attachment
	local settings = Config.Turret.Blood.Burst
	local attachment = Instance.new("Attachment")

	for _, source in emitters(settings) do
		local emitter = source:Clone()
		local keypoints = {}

		for _, keypoint in emitter.Size.Keypoints do
			table.insert(keypoints, NumberSequenceKeypoint.new(keypoint.Time, keypoint.Value * settings.Scale, keypoint.Envelope * settings.Scale))
		end

		emitter.Size = NumberSequence.new(keypoints)
		emitter:SetAttribute("EmitCount", settings.Count)
		emitter.Enabled = false
		emitter.Parent = attachment
	end

	return attachment
end

local function spray(settings: Types.SpraySettings): Attachment
	local attachment = Instance.new("Attachment")

	for _, source in emitters(settings) do
		local emitter = source:Clone()
		emitter.EmissionDirection = Enum.NormalId.Front
		emitter.SpreadAngle = Vector2.new(settings.Spread, settings.Spread)
		emitter.Speed = settings.Speed
		emitter.Lifetime = settings.Life
		emitter.Size = settings.Size
		emitter.Acceleration = Vector3.yAxis * -settings.Fall
		emitter.Drag = 0
		emitter:SetAttribute("EmitCount", settings.Count)
		emitter.Enabled = false
		emitter.Parent = attachment
	end

	return attachment
end

local function emit(name: string, build: () -> Attachment, limb: BasePart, at: Vector3, toward: Vector3)
	made[name] = made[name] or build()

	local attachment = made[name]:Clone()
	attachment.Name = "Blood"
	attachment.Parent = limb
	attachment.WorldCFrame = CFrame.lookAt(at, at + toward)

	for _, emitter in attachment:GetChildren() do
		if emitter:IsA("ParticleEmitter") then
			emitter:Emit(emitter:GetAttribute("EmitCount") :: number)
		end
	end

	Debris:AddItem(attachment, Config.Turret.Blood.Clear)
end

local function limbs(target: Model): { BasePart }
	local list = {}

	for _, part in target:GetChildren() do
		if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" and part.Transparency < 1 then
			table.insert(list, part)
		end
	end

	return list
end

local function wound(target: Model, point: Vector3, travel: Vector3): (BasePart?, Vector3, Vector3)
	local list = limbs(target)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = list
	params.RespectCanCollide = false

	local reach = Config.Turret.Blood.Reach
	local entry = workspace:Raycast(point - travel * reach, travel * reach * 2, params)

	if entry then
		local exit = workspace:Raycast(point + travel * reach, travel * -reach * 2, params)
		return entry.Instance :: BasePart, entry.Position, if exit then exit.Position else entry.Position
	end

	local best: BasePart?, nearest, at = nil, math.huge, point

	for _, limb in list do
		local surface = limb:GetClosestPointOnSurface(point)
		local distance = (surface - point).Magnitude

		if distance < nearest then
			best, nearest, at = limb, distance, surface
		end
	end

	return best, at, at
end

function Blood.Spew(target: Model, point: Vector3, travel: Vector3): Vector3
	local settings = Config.Turret.Blood
	local limb, entry, exit = wound(target, point, travel)
	if not limb then return point end

	emit("Burst", burst, limb, entry, -travel)

	emit("Back", function()
		return spray(settings.Back)
	end, limb, entry, -travel)

	emit("Through", function()
		return spray(settings.Through)
	end, limb, exit, travel)

	return entry
end

return Blood
