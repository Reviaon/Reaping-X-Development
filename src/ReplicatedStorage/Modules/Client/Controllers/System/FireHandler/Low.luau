local Fire = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Fire")
local Flames = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Effects/Flames")
local SoundService = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Effects/SoundService")

local Config = require("./Config")
local Types = require("./Types")

local Low = {}

local known: { [Instance]: Types.Low } = setmetatable({}, { __mode = "k" }) :: any

local function scaled(sequence: NumberSequence, by: number): NumberSequence
	local points = {}

	for _, point in sequence.Keypoints do
		table.insert(points, NumberSequenceKeypoint.new(point.Time, point.Value * by, point.Envelope * by))
	end

	return NumberSequence.new(points)
end

local function meet(source: Instance): Types.Low
	local low = known[source]
	if low then return low end

	local made: Types.Low = { Emitters = {}, Lights = {}, Height = 1, Out = Fire.IsOut(source) }

	for _, item in source:GetDescendants() do
		if item:IsA("ParticleEmitter") then
			made.Emitters[item] = item.Size
		elseif item:IsA("Light") then
			made.Lights[item] = item.Brightness
		end
	end

	known[source] = made

	return made
end

local function set(low: Types.Low, height: number)
	if low.Height == height then return end
	low.Height = height

	for emitter, size in low.Emitters do
		emitter.Size = scaled(size, height)
	end

	for light, brightness in low.Lights do
		light.Brightness = brightness * height
	end
end

local function puff(source: Instance, low: Types.Low)
	local spent = source:GetAttribute(Fire.Config.Out) == "Spent"

	for emitter in low.Emitters do
		if not spent then
			emitter:Clear()
		end
	end

	local flame = Flames.Take(Config.Low.Puff, workspace.Terrain, CFrame.new(Fire.Middle(source) - Vector3.yAxis * Fire.Config.Lift))

	if flame then
		Flames.Catch(flame)
		Flames.Drop(flame, true)
	end

	if not spent then
		SoundService:TryPlay(Config.Sounds.Out, { Parent = source })
	end
end

local function look(source: Instance, clock: number)
	local settings = Config.Low
	local low = meet(source)
	local out = Fire.IsOut(source)

	if out and not low.Out then
		puff(source, low)
	elseif low.Out and not out then
		SoundService:TryPlay(Config.Sounds.Ignite, { Parent = source })
	end

	low.Out = out

	if not out then
		local share = math.clamp(Fire.Left(source, clock) / settings.Last, 0, 1)
		set(low, math.ceil((settings.Least + (1 - settings.Least) * share) * settings.Steps) / settings.Steps)
	end
end

function Low.Run()
	while true do
		local eye, clock = workspace.CurrentCamera.CFrame.Position, workspace:GetServerTimeNow()

		for _, source in Fire.All() do
			if not Fire.Kind(source) and (Fire.Middle(source) - eye).Magnitude <= Config.Low.Range then
				look(source, clock)
			end
		end

		task.wait(Config.Low.Poll)
	end
end

return Low
