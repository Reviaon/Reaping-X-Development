--[[@
	**Splashes**: water thrown up where something goes into it or comes out, over the `Ripples` ring. Clients only
	- **A splash** is one sheet in the middle and a few standing round it, each a painted flipbook that turns to the camera
	- **The lake's own look:** each sheet is a see-through blue body under bright lines, coloured in `Config.Layers` as `StylizedWater` draws the lakes
	- **Leaning out:** a sheet on the left of the splash, as the camera sees it, leans left, and one on the right leans right, so flat sheets read as a crown from any side
	- **Kinds** are entries in `Config.Kinds`; `Emit` sizes one by its `scale`
	- **No particles:** sheets are pooled `SurfaceGui` parts, like the ripples. Low graphics levels cap particles over the whole screen, and a splash made of a few would often not show
	- **`PreloadList`** is for `PreloadHandler`, so the first splash isn't missed while they load. It hands over labels, because `PreloadAsync` fails on a bare image id, and keeps them drawn in a corner pixel: an image never drawn before comes up a frame or more late
]]
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Config = require("@self/Config")
local Pool = require("@self/Pool")
local Types = require("@self/Types")

local Splashes = {}

local rng = Random.new()
local connection: RBXScriptConnection? = nil

local function step(delta: number)
	local camera = workspace.CurrentCamera

	if camera and Pool.Step(delta, camera.CFrame.Position) == 0 and connection then
		connection:Disconnect()
		connection = nil
	end
end

local function pick(range: NumberRange): number
	return rng:NextNumber(range.Min, range.Max)
end

function Splashes.Has(kind: string): boolean
	return Config.Kinds[kind] ~= nil
end

function Splashes.Emit(kind: string, at: Vector3, scale: number?)
	if not RunService:IsClient() then return end

	local spec: Types.Kind? = Config.Kinds[kind]

	if not spec then
		warn(`[Splashes] No kind "{kind}" in Splashes/Config`)
		return
	end

	local by = scale or 1
	local camera = workspace.CurrentCamera
	if by <= 0 or not camera or (camera.CFrame.Position - at).Magnitude > Config.Range then return end

	local size, life = spec.Size * by, spec.Life * math.sqrt(by)
	local eye, right = camera.CFrame.Position, camera.CFrame.RightVector
	local start = math.atan2(right.Z, right.X) + math.rad(rng:NextNumber(-Config.Turn, Config.Turn))

	local function throw(point: Vector3, height: number, side: number)
		Pool.Throw({
			Look = if math.abs(side) > Config.Side then Config.Looks.Fan else Config.Looks.Middle,
			Flip = side < -Config.Side,
			At = point,
			Size = height,
			Foot = pick(Config.Foot),
			Life = life * (1 + rng:NextNumber(-Config.LifeVary, Config.LifeVary)),
		}, eye)
	end

	throw(at, size * Config.Middle, 0)

	for index = 1, spec.Sheets do
		local bearing = start + (index - 1) / spec.Sheets * math.pi * 2
		local out = Vector3.new(math.cos(bearing), 0, math.sin(bearing))

		throw(at + out * spec.Spread * size, size * pick(Config.Vary), out:Dot(right))
	end

	if not connection then
		connection = RunService.RenderStepped:Connect(step)
	end
end

function Splashes.PreloadList(): { ImageLabel }
	local list = {}
	local warm = Instance.new("ScreenGui")
	warm.Name = Config.Warm
	warm.ResetOnSpawn = false

	for _, look in Config.Looks do
		for _, image in look do
			local label = Instance.new("ImageLabel")
			label.Image = image
			label.Size = UDim2.fromOffset(1, 1)
			label.BackgroundTransparency = 1
			label.ImageTransparency = 0.99
			label.Parent = warm
			table.insert(list, label)
		end
	end

	warm.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

	return list
end

return Splashes
