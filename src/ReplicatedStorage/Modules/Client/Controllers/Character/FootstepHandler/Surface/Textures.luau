--[[@
	**Floor textures**: what a textured floor really looks like, so prints match it rather than the bare part colour
	- **Why:** a floor with a MaterialVariant or SurfaceAppearance draws its colour from that texture, and a game script can't read the texture (`ColorMap` needs Plugin capability)
	  - Bare part colours here are often grey-white or bluish while the floor shows tan sand or brown dirt
	- **Variants:** the variant texture's average colour, multiplied into the part's `Color` the way Roblox draws it; a variant left out counts as white (the part colour alone)
	- **Surface:** a SurfaceAppearance hides the part colour; its texture's average, times the appearance's own `Color`
	- **Measured** from each texture's Roblox thumbnail (alpha-weighted mean, 2026-11-28); a new floor texture is a line here
	- **One-off floors:** a `FootstepColor` Color3 attribute on a part (`Config.ColorAttribute`) wins over everything
]]
local Types = require("../Types")

return {
	Variants = {
		GrassAnime = Color3.fromRGB(130, 130, 130), --@ rbxassetid://123508527821878, grey: shaded by the part colour
		StylizedSand = Color3.fromRGB(192, 143, 97), --@ rbxassetid://85202561057664, tan
		StylizedRock = Color3.fromRGB(120, 120, 120), --@ rbxassetid://76516832449483, the gravel on Sand
		StylizedRockV2 = Color3.fromRGB(96, 96, 96), --@ rbxassetid://101288119531371
		StylizedRockV2_2 = Color3.fromRGB(96, 96, 96), --@ same texture as StylizedRockV2
		StylizedRockV4 = Color3.fromRGB(100, 100, 100), --@ rbxassetid://131686841276095
		StylizedDirt = Color3.fromRGB(133, 91, 56), --@ rbxassetid://103483930512156, brown
		StylizedDirt_2 = Color3.fromRGB(133, 91, 56), --@ same texture as StylizedDirt
		StylizedWood = Color3.fromRGB(133, 81, 29), --@ rbxassetid://140523871661881
		MudAnime = Color3.fromRGB(119, 119, 119), --@ rbxassetid://130903758624021
		Roofs = Color3.fromRGB(91, 67, 53), --@ rbxassetid://72553214702723
	},
	Surface = Color3.fromRGB(84, 85, 89), --@ The map's rock and stone SurfaceAppearances, 17 textures averaging 57–96 grey (one 184 outlier)
} :: Types.Textures
