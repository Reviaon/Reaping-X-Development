--[[@
	**ProjectileLibrary**: how every projectile looks, sounds and lands
	- **`Looks/<Name>`**: one per projectile, found by its settings' `look`, else its thrown weapon or model name. It lists only what differs from `Looks/Default`
	  - **Trail** behind it, **Motion** in the air, **Quiver** once stuck, **Whiz** past a head, **Impact** sound and size
	- **`Surfaces/<Kind>`**: one per kind of ground, found by what was struck: how deep a shot goes in, what flies off, what it sounds like, and how flat a shot skips off it
	- **A new projectile or surface** is a new module here; nothing else changes
]]
local Types = require("@self/Types")

export type Look = Types.Look
export type Surface = Types.Surface
export type Chips = Types.Chips
export type Whiz = Types.Whiz

local ProjectileLibrary = {}

local DEFAULT = "Default"
local FALLBACK = "Stone"
local BODY = "Flesh"
local PLAIN = { [Enum.Material.Plastic] = true, [Enum.Material.SmoothPlastic] = true }

local looks: { [string]: Types.Look } = {}
local surfaces: { [string]: Types.Surface } = {}
local materials: { [Enum.Material]: string } = {}
local variants: { [string]: string } = {}
local names: { { Word: string, Kind: string } } = {}

local function merged(base: { [string]: any }, over: { [string]: any }): { [string]: any }
	local made = table.clone(base)

	for key, value in over do
		local under = made[key]
		local whole = typeof(value) ~= "table" or typeof(under) ~= "table" or #value > 0
		made[key] = if whole then value else merged(under, value)
	end

	return made
end

for _, module in script.Surfaces:GetChildren() do
	if not module:IsA("ModuleScript") then continue end

	local surface: Types.Surface = (require :: any)(module)
	surfaces[module.Name] = surface

	for _, material in surface.Materials do
		materials[material] = module.Name
	end

	if surface.Variants then
		for _, variant in surface.Variants do
			variants[variant] = module.Name
		end
	end

	if surface.Names then
		for _, word in surface.Names do
			table.insert(names, { Word = string.lower(word), Kind = module.Name })
		end
	end
end

function ProjectileLibrary.Look(name: string?): Types.Look
	local key = name or DEFAULT
	local known = looks[key]
	if known then return known end

	local default = (require :: any)(script.Looks:FindFirstChild(DEFAULT))
	local module = script.Looks:FindFirstChild(key)
	local look = if module and key ~= DEFAULT then merged(default, (require :: any)(module)) else default

	looks[key] = look :: any

	return looks[key]
end

local function named(part: BasePart): string?
	local name = string.lower(part.Name)

	for _, entry in names do
		if string.find(name, entry.Word, 1, true) then return entry.Kind end
	end

	return nil
end

function ProjectileLibrary.KindOf(result: RaycastResult): string
	local hit = result.Instance
	local plain = PLAIN[result.Material] == true
	local model = hit:FindFirstAncestorWhichIsA("Model")

	if model and model:FindFirstChildOfClass("Humanoid") then return BODY end

	if hit:IsA("BasePart") and not hit:IsA("Terrain") then
		local kind = variants[hit.MaterialVariant] or (if plain then named(hit) else nil)
		if kind then return kind end
	end

	return materials[result.Material] or FALLBACK
end

function ProjectileLibrary.Surface(result: RaycastResult): Types.Surface
	return surfaces[ProjectileLibrary.KindOf(result)]
end

function ProjectileLibrary.Kinds(): { [string]: Types.Surface }
	return surfaces
end

return ProjectileLibrary
