--[[@
	**Eyes**: eyeshine. In the dark, the eyes of a mob whose head faces the camera catch the light, as a real wolf's do
	- **Only when it looks this way,** so a pair of lights in the trees means something is watching; it turns its head and they go out
	- **Fades in** with distance: close up, its own eyes are what is seen
	- **For any mob** with an `eyes` child in its MobLibrary entry. Costs one part's colour, no light
]]
local Lighting = game:GetService("Lighting")
local MobLibrary = game:GetService("ReplicatedStorage"):WaitForChild("Libraries"):WaitForChild("MobLibrary")

local MobTypes = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Character/MobTypes")

local Config = require("./Config")
local Types = require("./Types")

local Eyes = {}

local STEP = 0.02

local function ramp(value: number, from: number, to: number): number
	return math.clamp((value - from) / (to - from), 0, 1)
end

function Eyes.Find(model: Model): Types.Eyes?
	local entry = MobLibrary:FindFirstChild(model:GetAttribute(Config.Mob) :: string)
	local module = entry and entry:FindFirstChild(Config.Eyes.Folder)
	if not module or not module:IsA("ModuleScript") then return nil end

	local settings: MobTypes.Eyes = require(module) :: any
	local part = model:FindFirstChild(settings.part, true)
	local head = model:FindFirstChild(settings.bone, true)
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if not part or not part:IsA("BasePart") or not head or not head:IsA("Bone") or not humanoid then return nil end

	return {
		Part = part,
		Bone = head,
		Root = model:FindFirstChild("HumanoidRootPart") :: BasePart,
		Rest = head.WorldCFrame.Rotation:ToObjectSpace((model:FindFirstChild("HumanoidRootPart") :: BasePart).CFrame.Rotation),
		Humanoid = humanoid,
		Shine = settings.shine,
		Skin = part:FindFirstChildOfClass("SurfaceAppearance"),
		Material = part.Material,
		Color = part.Color,
		Level = 0,
		Lit = false,
	}
end

function Eyes.Rest(eyes: Types.Eyes)
	eyes.Level = 0
	if not eyes.Lit then return end

	eyes.Lit = false
	eyes.Part.Material = eyes.Material
	eyes.Part.Color = eyes.Color

	if eyes.Skin then
		eyes.Skin.Parent = eyes.Part
	end
end

function Eyes.Step(eyes: Types.Eyes, dt: number, camera: Vector3, away: number)
	local settings = Config.Eyes
	local dark = ramp(-Lighting:GetSunDirection().Y, settings.Dusk[1], settings.Dusk[2])
	local wanted = dark * ramp(away, settings.Away[1], settings.Away[2])

	if wanted > 0 and eyes.Humanoid.Health > 0 then
		local frame = eyes.Bone.TransformedWorldCFrame
		local look = (frame.Rotation * eyes.Rest).LookVector

		wanted *= ramp(look:Dot((camera - frame.Position).Unit), settings.Facing[1], settings.Facing[2])
	else
		wanted = 0
	end

	local level = eyes.Level + (wanted - eyes.Level) * (1 - math.exp(-settings.Rate * dt))

	if wanted == 0 and level < STEP then
		Eyes.Rest(eyes)
		return
	end

	if not eyes.Lit then
		eyes.Lit = true
		eyes.Part.Material = Enum.Material.Neon

		if eyes.Skin then
			eyes.Skin.Parent = nil
		end
	elseif math.abs(wanted - eyes.Level) < 1e-3 then
		return
	end

	eyes.Level = level
	eyes.Part.Color = Color3.new():Lerp(eyes.Shine, level)
end

return Eyes
