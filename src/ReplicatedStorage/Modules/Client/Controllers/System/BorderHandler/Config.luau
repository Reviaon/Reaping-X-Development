--[[@
	**BorderHandler config**: how the arena's shell is drawn, and how it stops this client's own body
	- Hexagon cells are drawn only near the player, fading in as they come close and brightest nearest them (`Reveal`), and round anything that strikes it
	- Each cell is two textured quads laid flat on the shell: Astra's `Edge` outline over a faint `Fill`, tinted by `Line`
	- **At rest** (`Idle`), soft bands of brighter cells rise up the shell, over a faint shimmer
	- **A strike** (`Impact`) glows inside whole cells, the struck one first, spreading out ring by ring of cells in the grid itself; cells never grow, so outlines never overlap
	- **A breach** (`Breach`) is the same in a softer key, where something passes through the shell (the retrieval helicopter)
	- **Closing in** (`Film`): the cells round anyone getting close to the shell glow like a strike, ring by ring from their nearest point, more the closer they are, breathing a little
	- **The wall** (`Wall`) stops this client's character the moment it reaches the shell, before the server's knockback arrives
]]
local Types = require("./Types")

return {
	Folder = { "World", "Visuals" }, --@ Under Workspace
	Cell = 4 / 1.5, --@ Studs from a hexagon's middle to its corners (Jae: 1.5× smaller than the first 4)
	Pole = 75, --@ Degrees of elevation past which no cells are drawn (the dome's top)
	MaxCells = 700, --@ Most cells drawn at once
	Quantum = 0.02, --@ Least change in a cell's look that's written to its beams

	Reveal = {
		Far = 60, --@ Studs from the shell the player starts seeing it
		Near = 6, --@ Studs from the shell it's fully shown
		Reach = 42, --@ Studs across the shell round the player's nearest point that are drawn
		Falloff = 1.8, --@ How sharply cells dim away from the player's nearest point; the nearest are brightest, the rim of `Reach` is gone
	},

	Textures = { --@ Astra's hexagon set (image ids, resolved from Jae's decals); files in `assets/vfx/hex-shield`
		Edge = "rbxassetid://120356498910547",
		Fill = "rbxassetid://73239558445500",
		Ring = "rbxassetid://98236236807961", --@ 8×8 flipbook; unused (Jae: impacts stay in the grid)
		Flash = "rbxassetid://137519078226877", --@ 4×4 flipbook; unused
		Shimmer = "rbxassetid://83674518969585", --@ 4×4 flipbook; unused, beams can't play flipbooks
		Grid = "rbxassetid://125852661755872", --@ Seamless grid; unused for now
	},

	Art = {
		Width = 0.906, --@ Share of the cell images' width the hexagon spans, corner to corner
		Height = 0.785, --@ Share of their height it spans
	},

	Line = {
		Brightness = 2,
		Edge = 0.25, --@ Opacity of the outline at rest, at the player's nearest point
		Fill = 0.03, --@ Opacity of the fill at rest
		Color = Color3.fromRGB(70, 170, 255), --@ At rest
		Hot = Color3.fromRGB(200, 245, 255), --@ Where a band or a strike lights it
	},

	Idle = {
		Speed = 5, --@ Studs per second the bands rise
		Spacing = 22, --@ Studs between bands
		Width = 4.5, --@ Studs either side of a band's middle it fades over
		Edge = 0.6, --@ Outline opacity a band adds at its middle
		Fill = 0.18, --@ Fill opacity it adds
		Heat = 0.65, --@ How far it turns the colour toward `Hot`
		Shimmer = 0.15, --@ Share of the band's lift the faint cell-to-cell shimmer adds
		Drift = 0.7, --@ How fast the shimmer drifts
		Scale = 0.07, --@ How tightly the shimmer varies from cell to cell, per stud
	},

	Film = { --@ The cells round anyone getting close to the shell glow the way a strike does, more the closer they are (Jae)
		Gap = 14, --@ Studs from the shell the glow starts
		Near = 3, --@ Studs from the shell it's full: where the server strikes a body (`BorderService` `Contact.Reach`)
		Curve = 1.6, --@ How sharply it builds as they close in; higher holds it back until they're close
		Rings = 3, --@ Rings of cells round their nearest point it reaches, dimming toward the last
		Taper = 0.8, --@ How sharply it dims ring by ring, reaching nothing just past `Rings`
		Fill = 0.85, --@ Fill opacity at full, at their nearest cell
		Edge = 0.3, --@ Outline opacity it adds there
		Heat = 1, --@ How far it turns the colour toward `Hot`
		Throb = 0.25, --@ Share of the glow that breathes in and out
		Rate = 5, --@ Breaths per second, in radians
		Others = true, --@ Whether other players near the shell set it glowing too, as well as this client's
	},

	Impact = {
		Speed = 28, --@ Studs per second the lit rings spread
		Width = 0.85, --@ Rings of cells lit at once round the front; narrow, so it reads as an expanding ring
		Rings = 6, --@ Rings of cells it reaches past the struck one, dimming toward the last
		Taper = 0.7, --@ How sharply it dims ring by ring, reaching nothing just past `Rings`; no hard edge
		Life = 1.1, --@ Seconds it lasts; long enough for the front to reach `Rings`
		Hold = 0.6, --@ How fast the front dims as it travels; lower keeps it bright farther out
		Core = 0, --@ Rings of cells round the struck one that flash with it
		Swell = 0, --@ Seconds the flash takes to come up; 0 is at once
		FlashLife = 0.2, --@ Seconds the struck cell stays fully lit
		Edge = 0.3, --@ Outline opacity a lit cell gains; kept low, so the glow sits inside the cells
		Fill = 0.9, --@ Fill opacity at a lit cell: the glow itself
		View = 450, --@ Studs from the camera a strike is drawn
		Max = 16, --@ Most strikes and breaches at once; the oldest goes first
	},

	Breach = { --@ Something passing through the shell (the retrieval helicopter emerging, Jae): a strike's softer cousin, a glow swelling in round where it comes through and one faint ring drifting out (fields as `Impact`)
		Speed = 13,
		Width = 1.6,
		Rings = 8,
		Taper = 0.6,
		Life = 2.6,
		Hold = 1.2,
		Core = 2, --@ Rings of cells round the crossing that glow while it passes through, dimmer outward
		Swell = 0.35,
		FlashLife = 1.4,
		Edge = 0.2,
		Fill = 0.55,
		View = 3000, --@ Studs from the camera it is drawn; far, since the helicopter's arrival is seen from across the arena, where its cells blur into one soft patch
	},

	Wall = {
		Margin = 1.5, --@ Studs inside the shell this client's root is stopped at; inside the server's `Contact.Reach`, so the server still strikes it
		Catch = 8, --@ Studs past the shell a root is still pushed back in; farther out is left to the server
		Every = 0.6, --@ Seconds between this client's own strikes while it leans on the wall
		Match = 8, --@ Studs within which the server's strike for the same touch is skipped, as already shown
		MatchTime = 0.8, --@ Seconds after this client's own strike the server's is skipped
	},
} :: Types.Config
