local AssetService = game:GetService("AssetService")
local Assets = require("../Assets")
local Artwork = require("./Artwork")
local CausticMotion = require("./CausticMotion")
local Types = require("../Types")

local CausticTexture = {}
local cache: { [string]: Content | false } = {}
local animations = {}
local editables: { [string]: Content | false } = {}

local function editable(uri: string): Content?
	while editables[uri] == false do
		task.wait()
	end
	local cached = editables[uri]
	if cached then
		return cached
	end
	editables[uri] = false
	local ok, image = pcall(AssetService.CreateEditableImageAsync, AssetService, Content.fromUri(uri))
	if not ok then
		editables[uri] = nil
		warn(`[StylizedWater] Skipping {uri}: {image}`)
		return nil
	end
	local content = Content.fromObject(image)
	editables[uri] = content
	return content
end

local function map(uri: string, live: boolean): Content?
	if uri == "" then
		return nil
	end
	return if live then editable(uri) else Content.fromUri(uri)
end

local function keyOf(settings: Types.Settings): string
	local shape = `{settings.TextureSize}|{settings.Cells}|{settings.LineWidth}|{settings.GlowWidth}|{settings.LineVariation}|{settings.Seed}|{settings.NoiseSize}|{settings.NoisePeriod}|{settings.NoiseOctaves}|{settings.GapOpacity}|{settings.LineOpacity}|{settings.LineSoftness}`
	if settings.TintMask then
		return `{shape}|mask`
	end
	return `{shape}|{settings.DeepColor:ToHex()}|{settings.ShallowColor:ToHex()}|{settings.GlowColor:ToHex()}|{settings.LineColor:ToHex()}`
end

function CausticTexture.CanAnimate(settings: Types.Settings): boolean
	if settings.CausticBreakup <= 0 or settings.CausticBreakupSpeed == 0 or settings.CausticFPS <= 0 then
		return false
	end
	return settings.TintMask or settings.CausticTexture == "" or settings.CausticTexture == Assets.Surface
end

function CausticTexture.Acquire(settings: Types.Settings)
	local key = `{keyOf(settings)}|{settings.CausticBreakup}|{settings.CausticBreakupSpeed}|{settings.CausticFPS}`
	while animations[key] == false do
		task.wait()
	end
	local motion = animations[key]
	if not motion then
		animations[key] = false
		local ok, result = pcall(CausticMotion.new, settings)
		if not ok then
			animations[key] = nil
			warn(`[StylizedWater] Using fixed caustics: {result}`)
			return nil
		end
		motion = result
		motion.Key = key
		motion.Users = 0
		animations[key] = motion
	end
	motion.Users += 1
	return motion
end

function CausticTexture.Release(motion)
	if motion then
		motion.Users -= 1
		if motion.Users == 0 then
			animations[motion.Key] = nil
			motion:Destroy()
		end
	end
end

function CausticTexture.Get(settings: Types.Settings): Content
	if settings.TintMask then
		return Content.fromUri(Assets.Mask)
	end
	if settings.CausticTexture ~= "" and not (settings.Clear and settings.CausticTexture == Assets.Surface) then
		return Content.fromUri(settings.CausticTexture)
	end
	local key = keyOf(settings)
	while cache[key] == false do
		task.wait()
	end
	local content = cache[key]
	if content then
		return content
	end
	cache[key] = false
	local ok, result = pcall(Artwork.Draw, settings, "Surface", settings.TextureSize)
	if not ok then
		cache[key] = nil
		error(result)
	end
	local made = Content.fromObject(result)
	cache[key] = made
	return made
end

function CausticTexture.Appearance(settings: Types.Settings, texture: Content): SurfaceAppearance?
	local name = if settings.TintMask then "Mask" else "Surface"
	local template = script.Parent.Parent.Assets:FindFirstChild(name)
	local tint = if settings.TintMask then settings.LineColor else settings.SurfaceTint
	if template and template:IsA("SurfaceAppearance") and template.ColorMapContent == texture
		and template.NormalMapContent.Uri == settings.NormalTexture
		and template.RoughnessMapContent.Uri == settings.RoughnessTexture then
		local appearance = template:Clone()
		appearance.Name = "WaterMaterial"
		appearance.Color = tint
		return appearance
	end
	local live = texture.SourceType == Enum.ContentSourceType.Object
	local maps = {ColorMap = texture} :: {[string]: Content}
	maps.NormalMap = map(settings.NormalTexture, live)
	maps.RoughnessMap = map(settings.RoughnessTexture, live)
	local ok, appearance = pcall(AssetService.CreateSurfaceAppearanceAsync, AssetService, maps)
	if not ok then
		warn(`[StylizedWater] Using color only: {appearance}`)
		return nil
	end
	appearance.Name = "WaterMaterial"
	appearance.Color = tint
	if settings.Clear then
		appearance.AlphaMode = Enum.AlphaMode.Transparency
	end
	return appearance
end

return CausticTexture

