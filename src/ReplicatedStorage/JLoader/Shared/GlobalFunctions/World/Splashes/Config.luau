local Types = require("./Types")

return {
	Kinds = { --@ One per kind of arrival; `WaterSplash` picks the one named like its ripple, so a new ripple kind with a splash is a new entry here
		Entry = { --@ A body landing in the water
			Size = 8, --@ Studs high at scale 1; a dive leap or a long fall comes to 1.4 times that
			Sheets = 2, --@ Standing round the middle one, the first to its right as seen; more than a few and their lines tangle
			Spread = 0.42, --@ How far out they stand, as a share of `Size`
			Life = 1, --@ Seconds at scale 1; bigger ones hang longer
		},
		Exit = { --@ A body jumping out of it
			Size = 5.4,
			Sheets = 2,
			Spread = 0.38,
			Life = 0.85,
		},
		Shot = { --@ An arrow or a thrown weapon going in
			Size = 3,
			Sheets = 0,
			Spread = 0,
			Life = 0.6,
		},
	},

	Looks = { --@ Flipbooks of the lake's own web pulled up into the air, one image per layer. The waterline is 13 pixels off the bottom of each frame
		Middle = { Body = "rbxassetid://127652462647859", Lines = "rbxassetid://140429720924552" }, --@ Reaping_Water_SplashCrown_Body, _Lines
		Fan = { Body = "rbxassetid://83292072355403", Lines = "rbxassetid://137076957322603" }, --@ Reaping_Water_SplashFan_Body, _Lines, leaning right; flipped for the left
	},
	Layers = { --@ The sheets are white; these colour them as the lake is drawn (measured off the screen), so a change of water is a change here
		Body = { Color = Color3.fromRGB(14, 122, 180), Transparency = 0.35, LightInfluence = 1, Brightness = 1, Order = 0 }, --@ The water between the lines
		Lines = { Color = Color3.fromRGB(170, 246, 255), Transparency = 0, LightInfluence = 0.88, Brightness = 1, Order = 1 }, --@ The bright web, rim and drops; a little light of their own keeps them as bright as the lake's lines at night
	},
	Columns = 5, --@ All are 1020 x 1020, a 5 x 5 grid of 204-pixel frames played left to right, row by row
	Frames = 25,
	Tile = 204,
	Rush = 0.72, --@ How the frames are paced: under 1 they burst out quickly and fall slowly, 1 is even. The first few are hidden by the waves, so an even pace shows up late

	Middle = 1.1, --@ The middle sheet's height, against `Size`
	Vary = NumberRange.new(0.68, 0.95), --@ The others', each picked by itself, so no two splashes match
	LifeVary = 0.12, --@ Share each sheet's life differs by, so they don't fall as one
	Foot = NumberRange.new(0.39, 0.42), --@ How far up a sheet's middle is, as a share of its height, picked per sheet; under 0.436 its foot dips below the surface
	Side = 0.3, --@ How far to one side of the middle, as seen, a sheet stands before it leans that way
	Turn = 25, --@ Most degrees the ring is turned from square on to the camera, so no two splashes match
	Tilt = 35, --@ Most degrees a sheet tips back to face a camera above it; upright otherwise
	Most = 60, --@ Sheets up at once; the oldest is reused past it
	Range = 220, --@ Studs from the camera past which none is drawn
	Thickness = 0.02,
	Folder = "Splashes", --@ Made under World.Visuals (or Workspace) on the client
	Warm = "SplashSheets", --@ The ScreenGui whose corner pixel keeps the sheets ready to draw
} :: Types.Config
