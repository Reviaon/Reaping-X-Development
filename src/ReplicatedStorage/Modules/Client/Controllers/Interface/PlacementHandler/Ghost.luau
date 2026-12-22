local Fire = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Fire")

local Config = require("./Config")

local Ghost = {}

local STRIPPED = {
	"Decal",
	"SurfaceAppearance",
	"LuaSourceContainer",
	"ParticleEmitter",
	"Light",
	"Beam",
	"Trail",
	"Sound",
	"Fire",
	"Smoke",
	"Sparkles",
	"LayerCollector",
	"ProximityPrompt",
	"Highlight",
}

local function stripped(instance: Instance): boolean
	for _, class in STRIPPED do
		if instance:IsA(class) then return true end
	end

	return false
end

local function folder(): Instance
	local at: Instance? = workspace

	for _, segment in Config.Ghost.Folder do
		at = at and at:FindFirstChild(segment)
	end

	return at or workspace
end

function Ghost.Make(template: Model): Model
	local ghost = Fire.Strip(template:Clone())
	ghost.Name = Config.Ghost.Name

	local doomed: { Instance } = {}

	for _, descendant in ghost:GetDescendants() do
		if descendant:IsA("BasePart") then
			descendant.Anchored = true
			descendant.CanCollide = false
			descendant.CanQuery = false
			descendant.CanTouch = false
			descendant.Massless = true

			if descendant.Transparency >= 1 then
				descendant.CastShadow = false
				continue
			end

			descendant.Material = Config.Ghost.Material
			descendant.Transparency = Config.Ghost.Transparency
			descendant.CastShadow = Config.Ghost.Shadow

			if descendant:IsA("MeshPart") then
				descendant.TextureID = ""
			end
		elseif stripped(descendant) then
			table.insert(doomed, descendant)
		end
	end

	for _, instance in doomed do
		instance:Destroy()
	end

	return ghost
end

function Ghost.Show(ghost: Model)
	if not ghost.Parent then
		ghost.Parent = folder()
	end
end

function Ghost.Paint(ghost: Model, fits: boolean)
	local colour = if fits then Config.Ghost.Fits else Config.Ghost.Blocked

	for _, part in ghost:GetDescendants() do
		if part:IsA("BasePart") then
			part.Color = colour
		end
	end
end

return Ghost
