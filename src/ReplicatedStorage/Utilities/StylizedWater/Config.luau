--[[@
	**StylizedWater Config**: defaults for every water body.
	- **Found by:** `StylizedWater.Start()` binds every BasePart tagged `Tag`; the part is the volume and its top face is the surface.
	- **Override order:** these defaults, then `Presets/<Preset>`, then the part's attributes of the same name.
	- **Shapes:** Blocks give a rectangle, upright Cylinders a circle, `Infinite` a camera-following ocean.
	- **Asset slots:** `CausticTexture` takes an `rbxassetid://` image; empty draws the procedural web.
]]

local Assets = require("./Assets")

return {
	Tag = "StylizedWater", --@ CollectionService tag that marks a water volume
	Preset = "Ocean", --@ default Presets child

	TileSize = 256, --@ studs per seamless wave and caustic period
	Resolution = 48, --@ quads per TileSize edge
	SurfaceOffset = 0, --@ studs above the part's top face
	HidePart = true, --@ hide the tagged volume
	Infinite = false, --@ follow the camera with shared tiles instead of fitting the part
	Tiled = false, --@ cover the part with fixed shared tiles; one tile of work however large the lake
	ViewTiles = 6, --@ tile radius drawn around the camera when Infinite

	WaveHeight = 1.1, --@ studs, main swell amplitude
	WaveDetail = 0.35, --@ second octave share of WaveHeight
	WaveSpeed = 5, --@ studs per second the swell drifts
	WaveDirection = 35, --@ degrees, swell heading on the surface
	SwellHeight = 0, --@ studs, directional rolling swell on top of the noise
	SwellLength = 64, --@ studs between swell crests, snapped to fit TileSize
	SwellSharpness = 1.5, --@ crest pointiness, 1 is a plain sine
	SwellVariation = 0.8, --@ how much swell sets rise and fade, 0 keeps every crest equal
	SwellCross = 0.55, --@ share of a second crossing swell that breaks up the rhythm
	SwellCrossAngle = 32, --@ degrees between the main and crossing swell
	StormHeight = 1.6, --@ WaveHeight multiplier at full storm (`StylizedWater.SetStorm(1)`); weather fades it in
	StormSwell = 1.6, --@ SwellHeight multiplier at full storm
	StormDetail = 0.3, --@ added to WaveDetail at full storm, for choppier water
	StormSharpness = 1, --@ added to SwellSharpness at full storm, for steeper crests
	StormSpeed = 1.6, --@ how much faster the waves and caustic drift run at full storm
	StormBuild = 0.15, --@ storm share per second the sea builds toward `SetStorm`; one setting for every body
	StormSettle = 0.05, --@ storm share per second the sea calms, slower than it builds so a passing change of weather barely dips it
	NormalStrength = 1.85, --@ lighting slope multiplier, drives sun glints
	ShadeScale = 14, --@ approximate width of the drifting color patches in studs
	ShadeSpeed = 3.4, --@ patch motion in studs per second
	ShadeStrength = 0.4, --@ opacity of the moving color layer, 0 disables it
	ShadeDark = Color3.fromRGB(37, 48, 89),
	ShadeLight = Color3.fromRGB(109, 118, 141),

	CausticScale = 40, --@ studs per caustic texture repeat
	CausticSpeed = 0.68, --@ studs per second the caustics flow
	CausticDirection = 210, --@ degrees, caustic flow heading
	CausticWarp = 0.052, --@ texture units the caustic web wobbles
	CausticWarpScale = 3, --@ wobble noise repeats per tile
	CausticWarpSpeed = 5.4, --@ studs per second the wobble noise moves
	WarpRate = 15, --@ wobble recomputes per second
	CausticBreakup = 1, --@ local strand thinning and regrowth, 0 keeps the original artwork
	CausticBreakupSpeed = 1, --@ independent of flow and wave speed
	CausticFPS = 20, --@ maximum updates per second for the shared web
	CausticTexture = Assets.Surface, --@ empty generates a new web from the settings below
	NormalTexture = Assets.Normal, --@ fine ripples for sun highlights
	RoughnessTexture = Assets.Roughness, --@ reflection sharpness
	SurfaceTint = Color3.new(1, 1, 1), --@ multiplies the surface artwork
	TintMask = false, --@ use Assets.Mask with DeepColor and LineColor
	Clear = false, --@ see-through water over the surveyed bed; needs the part's `ShoreAttribute` (server `WaterService`), stays solid without it
	GapOpacity = 1, --@ opacity between the caustic lines of clear water
	LineOpacity = 1, --@ opacity of the lines themselves
	Ceiling = false, --@ draw the surface from below as well, for divers
	Layers = {} :: { [string]: any }, --@ what else clear water is made of: a `Layers` child by name and its settings
	ShoreAttribute = "Shore", --@ attribute on the part holding what `Shore/Survey` measured
	FlatSurface = false, --@ scroll a texture without dynamic meshes

	TextureSize = 512, --@ px, procedural caustic resolution
	Cells = 14, --@ caustic cells across one texture repeat
	LineWidth = 0.045, --@ cell units, bright line width
	LineSoftness = 1.06, --@ pixels each line's edge fades over in the animated web; more hides the pixels up close
	GlowWidth = 0.105, --@ cell units, soft halo around lines
	LineVariation = 1.04, --@ line width noise, 0 keeps lines even
	Seed = 7, --@ noise and cell layout seed

	DeepColor = Color3.fromRGB(32, 67, 90), --@ cell centres
	ShallowColor = Color3.fromRGB(12, 108, 149), --@ cell edges
	GlowColor = Color3.fromRGB(71, 154, 182), --@ halo around lines
	LineColor = Color3.fromRGB(130, 192, 220), --@ caustic lines

	Material = "SmoothPlastic", --@ Enum.Material name of the surface
	Reflectance = 0, --@ surface reflectance
	Transparency = 0, --@ surface transparency
	ClearSink = 900, --@ the same for clear tiles, which are wider; `DetailSink` and the depth sheets add to it
	HiddenVeil = 0.995, --@ how see-through the water is while `StylizedWater.SetShown(false)`; just under 1 because Roblox only loads textures it draws, and at 1 the water comes back white until they load
	DetailSink = 200, --@ studs the see-through near-camera layers' bounds reach under the water; Roblox draws see-through parts far to near by centre, so this keeps them behind ripples, splashes and foam on the surface instead of covering them when the camera is close

	UpdateRate = 30, --@ most wave mesh updates per second; each takes three frames, so it also caps at a third of the frame rate
	NearDistance = 450, --@ studs, chunks inside update every frame
	FarDistance = 1400, --@ studs, chunks past this freeze
	FarInterval = 4, --@ frames between updates for chunks between Near and Far

	NoiseSize = 128, --@ px, shared periodic noise table
	NoisePeriod = 4, --@ lattice cells across the first octave
	NoiseOctaves = 3, --@ octaves in the noise table
}

