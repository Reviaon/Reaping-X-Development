local RunService = game:GetService("RunService")

local StylizedWater = require("@game/ReplicatedStorage/Utilities/StylizedWater")

local Config = require("@self/Config")
local Types = require("@self/Types")
local Pool = require("@self/Pool")

local Ripples = {}

local connection: RBXScriptConnection? = nil

local function step(delta: number)
	if Pool.Step(delta) == 0 and connection then
		connection:Disconnect()
		connection = nil
	end
end

local function near(point: Vector3): boolean
	local camera = workspace.CurrentCamera
	return camera == nil or (camera.CFrame.Position - point).Magnitude <= Config.Range
end

function Ripples.Has(kind: string): boolean
	return Config.Kinds[kind] ~= nil
end

function Ripples.Emit(kind: string, at: Vector3, travel: Vector3?, options: Types.Options?)
	if not RunService:IsClient() then return end

	local spec = Config.Kinds[kind]

	if not spec then
		warn(`[Ripples] No kind "{kind}" in Ripples/Config`)
		return
	end

	if not near(at) then return end

	local given = options or {}
	local level = if travel then Vector3.new(travel.X, 0, travel.Z) else Vector3.zero

	if level.Magnitude < 1e-3 then
		if spec.Directional then return end
		level = Config.Fallback
	end

	local size = (given.Size or spec.Size) * (given.Scale or 1)
	local duration = given.Duration or spec.Duration
	if size <= 0 or duration <= 0 then return end

	local tile = Pool.Take()
	local centre = at + Vector3.yAxis * Config.Lift

	local anchor = given.Anchor

	tile.Part.Size = Vector3.new(size, size, Config.Thickness)
	tile.Part.CFrame = CFrame.lookAt(centre, centre + Vector3.yAxis, level.Unit)
	tile.Origin = tile.Part.CFrame
	tile.Anchor = anchor
	tile.AnchorFrom = if anchor then anchor.Position else Vector3.zero
	tile.Follow = if anchor then given.Follow or spec.Follow else 0
	tile.Drift = if given.Drift then Vector3.new(given.Drift.X, 0, given.Drift.Z) else Vector3.zero
	tile.Since = 0
	tile.Local = nil
	tile.Water = StylizedWater.SurfaceAt(centre) ~= nil
	tile.Gui.Brightness = if tile.Water then Config.WaterBrightness else 1

	if anchor and given.Attach then
		local level = Pool.Level(anchor, centre.Y)

		tile.Local = level:ToObjectSpace(tile.Origin)
		tile.Drift = level:VectorToObjectSpace(tile.Drift)
	end

	tile.Image.Image = spec.Image
	tile.Image.ImageColor3 = given.Color or Color3.new(1, 1, 1)
	tile.Image.ImageTransparency = given.Transparency or 0
	local first = math.clamp(spec.Start, 0, Config.Frames - 1)

	tile.Image.ImageRectOffset = Vector2.new((first % Config.Columns) * Config.Tile, math.floor(first / Config.Columns) * Config.Tile)
	tile.Frame = first
	tile.Age = first / Config.Frames * duration
	tile.Duration = duration

	if tile.Water then
		tile.Part.CFrame = Pool.Settle(tile, tile.Part.CFrame)
	end

	if not connection then
		connection = RunService.RenderStepped:Connect(step)
	end
end

function Ripples.Clear()
	if connection then
		connection:Disconnect()
		connection = nil
	end

	Pool.Clear()
end

return Ripples
