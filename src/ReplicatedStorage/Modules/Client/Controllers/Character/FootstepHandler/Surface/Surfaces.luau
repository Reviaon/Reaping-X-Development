--[[@
	**Surfaces**: what a floor sounds like, by name; the name is a folder of takes under `Storage.Sounds.Movement.FootstepsSfx`
	- **An attribute wins** (`Config.Surfaces.Attribute`, a surface's name on the part), for a floor the rules below get wrong
	- **Then the drawn material:** the arenas draw carpet, tiles and wood on Plastic parts through their MaterialVariant
	- **Then the part's name,** where a SurfaceAppearance hides the material altogether
	- **Then the material itself,** and `Fallback` for one not listed
]]
local Config = require("../Config")

local Surfaces = {}

local function named(name: string): string?
	local lower = string.lower(name)

	for _, entry in Config.Surfaces.Names do
		if string.find(lower, entry.Part, 1, true) then return entry.Surface end
	end

	return nil
end

function Surfaces.Of(instance: Instance, material: Enum.Material): string
	local settings = Config.Surfaces
	local plain = settings.Materials[material] or settings.Fallback

	if not instance:IsA("BasePart") or instance:IsA("Terrain") then return plain end

	local authored = instance:GetAttribute(settings.Attribute)
	if type(authored) == "string" then return authored end

	if instance:FindFirstChildWhichIsA("SurfaceAppearance") then return named(instance.Name) or plain end

	local variants = settings.Variants[material]

	return variants and variants[instance.MaterialVariant] or plain
end

return Surfaces
