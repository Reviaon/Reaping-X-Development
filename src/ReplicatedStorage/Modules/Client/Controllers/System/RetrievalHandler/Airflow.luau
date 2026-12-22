local Puffs = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Effects/Puffs")
local Carrier = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Carrier")

local Config = require("./Config")
local Types = require("./Types")

local Airflow = {}

local function smooth(value: number): number
	local x = math.clamp(value, 0, 1)
	return x * x * (3 - 2 * x)
end

local function anchor(root: BasePart, name: string, frame: CFrame): Attachment
	local made = Instance.new("Attachment")
	made.Name = name
	made.CFrame = frame
	made.Parent = root

	return made
end

local function ribbon(root: BasePart, side: number): Trail
	local settings = Config.Airflow.Vapour
	local scale = Carrier.Config.Scale
	local tip = Vector3.new(settings.Tip.X * side, settings.Tip.Y, settings.Tip.Z) * scale
	local half = Vector3.yAxis * (settings.Width / 2)

	local trail = Instance.new("Trail")
	trail.Attachment0 = anchor(root, "Vapour", CFrame.new(tip + half))
	trail.Attachment1 = anchor(root, "Vapour", CFrame.new(tip - half))
	trail.FaceCamera = true
	trail.Texture = settings.Texture
	trail.TextureMode = Enum.TextureMode.Stretch
	trail.Color = ColorSequence.new(settings.Color)
	trail.WidthScale = settings.Spread
	trail.Lifetime = settings.Life
	trail.LightInfluence = 1
	trail.MinLength = 1
	trail.Transparency = NumberSequence.new(1)
	trail.Enabled = false
	trail.Parent = root

	return trail
end

function Airflow.Make(rig: Types.Rig): Types.Airflow
	local settings = Config.Airflow
	local root = rig.Root
	local jets = {}

	for _, name in settings.Exhaust.Nozzles do
		local nozzle = rig.Model:FindFirstChild(name, true)
		if not nozzle or not nozzle:IsA("Attachment") then continue end

		local at = root.CFrame:PointToObjectSpace(nozzle.WorldPosition)
		local jet = anchor(root, "Exhaust", CFrame.lookAt(at, at + Vector3.zAxis))

		for _, puff in Puffs.Make(settings.Exhaust.Layers, jet) do
			puff.Emitter.Enabled = false
			table.insert(jets, puff)
		end
	end

	return { Trails = { ribbon(root, -1), ribbon(root, 1) }, Jets = jets, Shown = 0 }
end

local function vapour(airflow: Types.Airflow, pulled: number, speed: number, elapsed: number)
	local settings = Config.Airflow.Vapour
	local wanted = smooth((pulled - settings.From) / (settings.Full - settings.From)) * smooth(speed / settings.Speed)
	local shown = airflow.Shown + (wanted - airflow.Shown) * (1 - math.exp(-settings.Rate * elapsed))
	local on = shown > 0.03

	airflow.Shown = shown

	for _, trail in airflow.Trails do
		trail.Enabled = on

		local thin = 1 - (1 - settings.Transparency) * shown

		trail.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, thin),
			NumberSequenceKeypoint.new(0.35, 1 - (1 - thin) * 0.6),
			NumberSequenceKeypoint.new(1, 1),
		})
	end
end

local function exhaust(airflow: Types.Airflow, throttle: number)
	local on = throttle > Config.Airflow.Exhaust.Least

	for _, jet in airflow.Jets do
		jet.Emitter.Enabled = on
		jet.Emitter.Rate = jet.Count * throttle
	end
end

function Airflow.Step(airflow: Types.Airflow, pose: CFrame, velocity: Vector3, acceleration: Vector3, near: boolean, elapsed: number)
	if not near then
		vapour(airflow, 0, 0, elapsed)
		exhaust(airflow, 0)
		return
	end

	local settings = Config.Airflow.Exhaust
	local forward = pose.LookVector
	local throttle = velocity:Dot(forward) / settings.Speed + acceleration:Dot(forward) * settings.Push

	vapour(airflow, acceleration.Magnitude, velocity.Magnitude, elapsed)
	exhaust(airflow, math.clamp(throttle, 0, 1))
end

return Airflow
