local Water = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Water")

local Config = require("../Config")
local Surfaces = require("./Surfaces")
local Textures = require("./Textures")
local Types = require("../Types")

local Ground = {}

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude
params.RespectCanCollide = true
params.IgnoreWater = true

local function multiply(a: Color3, b: Color3): Color3
	return Color3.new(a.R * b.R, a.G * b.G, a.B * b.B)
end

local function colorOf(result: RaycastResult): (Color3, Color3)
	local instance = result.Instance

	if instance:IsA("Terrain") then
		local ok, color = pcall(instance.GetMaterialColor, instance, result.Material)
		local terrain = if ok then color else Color3.new(0.5, 0.5, 0.5)
		return terrain, terrain
	end

	local part = instance :: BasePart
	local authored = part:GetAttribute(Config.ColorAttribute)
	if typeof(authored) == "Color3" then return authored, part.Color end

	local surface = part:FindFirstChildWhichIsA("SurfaceAppearance")
	if surface then
		local look = multiply(Textures.Surface, surface.Color)
		return look, look
	end

	local variant = Textures.Variants[part.MaterialVariant]

	return if variant then multiply(part.Color, variant) else part.Color, part.Color
end

Ground.Look = colorOf

function Ground.Ignore(list: { Instance })
	params.FilterDescendantsInstances = list
end

local function probe(position: Vector3): RaycastResult?
	return workspace:Raycast(position + Vector3.yAxis * Config.RayUp, Vector3.yAxis * -(Config.RayUp + Config.RayDepth), params)
end

function Ground.Height(position: Vector3): number?
	local result = probe(position)
	return if result then result.Position.Y else nil
end

local function read(result: RaycastResult): Types.Ground
	local instance = result.Instance
	local look, paint = colorOf(result)
	local _, _, depth = Water.At(result.Position, 0)

	return {
		Position = result.Position,
		Normal = result.Normal,
		Material = result.Material,
		MaterialVariant = if instance:IsA("BasePart") and not instance:IsA("Terrain") then instance.MaterialVariant else "",
		Color = look,
		Paint = paint,
		Kind = Config.Materials[result.Material] or Config.Fallback,
		Surface = Surfaces.Of(instance, result.Material),
		Wet = depth ~= nil and depth > Config.Wet,
	}
end

function Ground.Under(position: Vector3): Types.Ground?
	local result = probe(position)
	return if result then read(result) else nil
end

--@ What a foot meets that way, which may be a wall
function Ground.Ahead(position: Vector3, way: Vector3): Types.Ground?
	local result = workspace:Raycast(position, way, params)
	return if result then read(result) else nil
end

return Ground
