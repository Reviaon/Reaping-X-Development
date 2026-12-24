--[[@
	**Slope**: leans every mob near the camera with the ground under its feet, uphill, downhill and across, instead of sinking into it
	- **From** two rays, one at its front feet and one at its hind feet (`World/Footing`), eased every frame; none while it stands still
	- **Settles** back to level as it leaves the ground, and lets go while it is limp or in a paired scene
	- **`Pitch`** is read by `Body`, which keeps the head from pointing into the hill
	- **`Ahead`** is how far the ground under its nose rises over the ground its feet are on, so the head comes up before the feet do
]]
local PairSceneService = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Combat/PairSceneService")
local Footing = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Footing")

local Config = require("./Config")
local Ground = require("./Ground")
local Types = require("./Types")

local Slope = {}

local DONE = 1e-3

function Slope.Find(model: Model): Types.Slope?
	local root = model:FindFirstChild("HumanoidRootPart")
	local stand = model:GetAttribute(Footing.Settings.Attribute)
	local height = model:GetAttribute(Footing.Settings.Height)
	if not root or not root:IsA("BasePart") or not root:FindFirstChild(Footing.Settings.Joint) then return nil end
	if typeof(stand) ~= "Vector3" or typeof(height) ~= "number" then return nil end

	return {
		Model = model,
		Root = root,
		Joints = Footing.Joints(root),
		Stand = stand,
		Height = height,
		Reading = Footing.Level,
		Velocity = Vector3.zero,
		Pitch = 0,
		Roll = 0,
		Lift = 0,
		ReadAt = 0,
		Held = false,
		Level = true,
	}
end

local function held(model: Model): boolean
	for name in Config.Off do
		if model:GetAttribute(name) == true then return true end
	end

	return PairSceneService.IsInScene(model)
end

local function lead(slope: Types.Slope): Vector3
	local ahead = slope.Velocity / Config.Slope.Rate

	return if ahead.Magnitude > Config.Slope.Lead then ahead.Unit * Config.Slope.Lead else ahead
end

local function read(slope: Types.Slope, now: number, near: boolean)
	local settings = Config.Slope
	if now < slope.ReadAt then return end

	slope.ReadAt = now + if near then settings.Near else settings.Far
	slope.Held = held(slope.Model)

	local frame = slope.Root.CFrame
	local from = slope.From
	if from and (from.Position - frame.Position).Magnitude < settings.Moved and from.LookVector:Dot(frame.LookVector) > settings.Turned then return end

	slope.From = frame

	local ahead = lead(slope)
	local reading = Footing.Read(frame + ahead, slope.Height, slope.Stand, Ground.Params())

	if not reading.Air and ahead.Magnitude > 0 then
		reading = table.clone(reading)
		reading.Lift -= ahead:Dot(frame.LookVector) * math.tan(reading.Pitch)
	end

	slope.Reading = reading
end

local function pace(slope: Types.Slope, dt: number)
	local position = slope.Root.Position
	local moved = if slope.Last then position - slope.Last else Vector3.zero

	slope.Last = position
	slope.Velocity += (Vector3.new(moved.X, 0, moved.Z) / dt - slope.Velocity) * (1 - math.exp(-Config.Slope.Speed * dt))
end

local function apply(slope: Types.Slope)
	local level = slope.Pitch == 0 and slope.Roll == 0 and slope.Lift == 0
	if level and slope.Level then return end

	slope.Level = level
	Footing.Set(slope.Joints, Footing.Lean(slope.Height, slope.Pitch, slope.Roll, slope.Lift))
end

function Slope.Step(slope: Types.Slope, now: number, dt: number, near: boolean)
	pace(slope, dt)
	read(slope, now, near)

	local settings = Config.Slope
	local reading = if slope.Held then Footing.Level else slope.Reading
	local ease = 1 - math.exp(-(if reading.Air then settings.Air else settings.Rate) * dt)
	local pitch, roll, lift = reading.Pitch - slope.Pitch, reading.Roll - slope.Roll, reading.Lift - slope.Lift

	if math.abs(pitch) < DONE and math.abs(roll) < DONE and math.abs(lift) < DONE * 10 then
		slope.Pitch, slope.Roll, slope.Lift = reading.Pitch, reading.Roll, reading.Lift
	else
		slope.Pitch += pitch * ease
		slope.Roll += roll * ease
		slope.Lift += lift * ease
	end

	apply(slope)
end

function Slope.Ahead(slope: Types.Slope, out: number): number
	local frame = slope.Root.CFrame
	local look = Vector3.new(frame.LookVector.X, 0, frame.LookVector.Z)
	if look.Magnitude < 1e-3 then return 0 end

	local ground = slope.Height - slope.Lift - math.tan(slope.Pitch) * out
	local hit = workspace:Raycast(frame.Position + look.Unit * out + Vector3.yAxis * slope.Height, Vector3.yAxis * -(slope.Height * 2 + out), Ground.Params())

	return if hit and hit.Normal.Y >= Config.Avoid.Walkable then hit.Position.Y - (frame.Position.Y - ground) else 0
end

function Slope.Rest(slope: Types.Slope)
	slope.Pitch, slope.Roll, slope.Lift = 0, 0, 0
	slope.From, slope.Last = nil, nil
	slope.Velocity = Vector3.zero
	apply(slope)
end

return Slope
