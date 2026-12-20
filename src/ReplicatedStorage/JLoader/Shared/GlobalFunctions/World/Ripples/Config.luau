local Types = require("./Types")

return {
	Kinds = { --@ Flipbook sheets laid flat on the water, one per kind of contact; a new kind is a new entry here. `Image` must be the Image asset id, not the Decal the Asset Manager shows (InsertService:LoadAsset(decal) gives its Texture)
		Entry = { --@ A body landing in the water
			Image = "rbxassetid://115187407254853", --@ Image id; the Decal Jae uploaded is 91960914591924
			Size = 14, --@ Studs across at scale 1 (the pack's 8, then 9.6, read small; the old 3D ripple reached about 19)
			Duration = 1.94, --@ Seconds the whole sheet lasts
			Start = 6, --@ First frame shown; the sheet opens on blank frames and reaches a third of its strength only by frame 8, so from 0 the ring came up late
			Directional = false,
			Follow = 0, --@ Share of its `Anchor`'s level travel since the emit the sheet is carried along; 0 stays where it landed. An emit with `Attach = true` ignores it: the sheet keeps its place, facing and `Drift` relative to the anchor, moving and turning with it
		},
		Exit = { --@ A body jumping out of the water: the Entry sheet, smaller and quicker, past its opening frames
			Image = "rbxassetid://115187407254853",
			Size = 7.5,
			Duration = 1.5,
			Start = 8,
			Directional = false,
			Follow = 0,
		},
		Wade = { --@ A foot planted in shallow water; the top of the sheet is the way the wader is going
			Image = "rbxassetid://94056345267830", --@ Decal 135098784575155
			Size = 4.5,
			Duration = 0.85,
			Start = 2,
			Directional = true,
			Follow = 0.8, --@ Carried with the wader so the crests keep up instead of trailing 14 studs behind at a walk
		},
		Drip = { --@ A small hit on the surface: a hand plunging in, rain, a pebble
			Image = "rbxassetid://124765043632034", --@ Decal 111690746957467
			Size = 2.1,
			Duration = 0.7,
			Start = 2,
			Directional = false,
			Follow = 0,
		},
	},
	Columns = 8, --@ Every sheet is 1024 x 1024, an 8 x 8 grid of 128-pixel frames played left to right, row by row
	Frames = 64,
	Tile = 128,
	MaxVisible = 80, --@ The oldest one is reused past this; rain on the water keeps a dozen or so up, and a storm's chop (`WeatherHandler` `Surf`) about 25 more
	Lift = 0.055, --@ Studs above the surface the sheet sits
	WaterBrightness = 2, --@ SurfaceGui Brightness of a sheet riding `StylizedWater`, so the white rings stand out from its bright caustic web; 3 starts to glow
	Thickness = 0.02,
	Range = 200, --@ Studs from the camera past which nothing is drawn
	Folder = "Ripples", --@ Made under World.Visuals (or Workspace) on the client
	Fallback = Vector3.new(0, 0, -1), --@ Facing for a sheet given no travel
} :: Types.Config
