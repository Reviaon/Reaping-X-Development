local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Jloader = require(ReplicatedStorage:WaitForChild("JLoader"))

local Slots = require("../Slots")
local Types = require("../Types")

local Impact = {}

type Copy = { Part: BasePart, Lights: { Light } }

local kinds: { [string]: { Copy } } = {}
local turns: { [string]: number } = {}
local flash: ColorCorrectionEffect? = nil
local flashStart = -math.huge
local flashShare = 0

local function copies(template: Instance?, count: number, parent: Instance): { Copy }
	local made: { Copy } = {}
	if not template or not template:IsA("BasePart") then return made end

	for _ = 1, count do
		local part = template:Clone() :: BasePart
		local copy: Copy = { Part = part, Lights = {} }

		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.Transparency = 1

		for _, item in part:GetDescendants() do
			if item:IsA("ParticleEmitter") then
				item.Enabled = false
			elseif item:IsA("Light") then
				item.Enabled = false
				table.insert(copy.Lights, item)
			end
		end

		part.Parent = parent
		table.insert(made, copy)
	end

	return made
end

local function take(kind: string): Copy?
	local list = kinds[kind]
	if not list or #list == 0 then return nil end

	turns[kind] = (turns[kind] or 0) % #list + 1

	return list[turns[kind]]
end

local function fire(copy: Copy?, at: CFrame, settings: Types.LightningSettings)
	if not copy then return end

	copy.Part.CFrame = at
	Jloader.GlobalFunctions.ForgeVFX.emit(copy.Part)

	for _, light in copy.Lights do
		light.Enabled = true
	end

	if #copy.Lights > 0 then
		task.delay(settings.LightTime, function()
			for _, light in copy.Lights do
				light.Enabled = false
			end
		end)
	end
end

local function sample(keys: { { number } }, t: number): (number, number)
	for index = 2, #keys do
		local a, b = keys[index - 1], keys[index]

		if t <= b[1] then
			local mix = (t - a[1]) / math.max(b[1] - a[1], 1e-3)

			return a[2] + (b[2] - a[2]) * mix, a[3] + (b[3] - a[3]) * mix
		end
	end

	return 0, 0
end

local function shake(at: Vector3, settings: Types.LightningSettings)
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then return end

	local away = Vector3.new(root.Position.X - at.X, 0, root.Position.Z - at.Z).Magnitude
	if away >= settings.ShakeRange then return end

	local camera = Jloader.GetHandler("CameraHandler")

	if camera then
		camera:Shake(settings.Shake, (1 - away / settings.ShakeRange) ^ 2)
	end
end

function Impact.Open(kit: Instance, parent: Instance, settings: Types.LightningSettings)
	kinds = {
		Ground = copies(kit:FindFirstChild(settings.Ground), settings.Copies, parent),
		Water = copies(kit:FindFirstChild(settings.Water), settings.Copies, parent),
		Charge = copies(kit:FindFirstChild(settings.Charge), settings.Copies, parent),
	}
	turns = {}
	flashStart, flashShare = -math.huge, 0

	local made = Instance.new("ColorCorrectionEffect")
	made.Name = "LightningFlash"
	made.Brightness = 0
	made.Contrast = 0
	made.Parent = workspace.CurrentCamera
	flash = made
end

function Impact.Hit(at: Vector3, normal: Vector3, water: boolean, sky: Vector3, settings: Types.LightningSettings)
	local ground = if water then take("Water") or take("Ground") else take("Ground")

	fire(ground, Slots.Upright(at, normal), settings)
	fire(take("Charge"), CFrame.new(sky), settings)

	local camera = workspace.CurrentCamera
	local eye = if camera then camera.CFrame.Position else at
	local share = math.clamp(1 - (eye - at).Magnitude / settings.FlashRange, 0, 1)
	local left = flashShare * (1 - math.clamp((os.clock() - flashStart) / settings.FlashTime, 0, 1))

	if share >= left then
		flashStart, flashShare = os.clock(), share
	end

	shake(at, settings)
end

function Impact.Step(now: number, settings: Types.LightningSettings)
	local effect = flash
	if not effect then return end

	local t = (now - flashStart) / settings.FlashTime

	if t >= 1 then
		if effect.Brightness ~= 0 or effect.Contrast ~= 0 then
			effect.Brightness, effect.Contrast = 0, 0
		end

		return
	end

	local brightness, contrast = sample(settings.Flash, math.max(t, 0))
	effect.Brightness = brightness * flashShare
	effect.Contrast = contrast * flashShare
end

function Impact.Idle(now: number, settings: Types.LightningSettings): boolean
	return now - flashStart >= settings.FlashTime
end

function Impact.Close()
	if flash then
		flash:Destroy()
		flash = nil
	end

	kinds = {}
	turns = {}
end

return Impact
