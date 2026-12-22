--[[@
	**LargeLake preset**: a big lake drawn with fixed shared tiles, so it costs one tile however wide it is.
	- **Used by:** parts whose `Preset` attribute is `LargeLake`; the part's top rectangle is the water, so fit it to the open water and tuck its edges under the banks.
	- **Clear:** the water is see-through once the server's survey (`WaterService`) reaches the client; `Layers` lists what is drawn under and on it.
	- **Swimming:** swimmers ride the drawn waves (Reaping-X `Water.At`), which stay within about 1.5 studs of the part's flat top in calm and 3.4 in a full storm.
]]

return {
	Tiled = true, --@ fixed shared tiles over the part
	TileSize = 192, --@ studs; snapped so whole tiles span the part
	Resolution = 28, --@ quads per tile edge; low waves need few vertices
	WaveHeight = 0.6, --@ studs of noise swell (0.4 read too flat in play)
	WaveDetail = 0.5, --@ second octave share
	WaveSpeed = 4, --@ studs per second
	SwellHeight = 0.75, --@ studs of rolling swell, scaled 0.1-2x by sets
	SwellLength = 48, --@ studs between crests
	SwellSharpness = 1.5, --@ crest pointiness
	StormHeight = 1.5, --@ WaveHeight multiplier at full storm; with StormSwell 1.7 the rarest crest reaches about 3.4 studs, where the Forest's low banks start, and shore wetting is only a fifth above calm
	StormSwell = 1.7, --@ SwellHeight multiplier at full storm
	StormDetail = 0.3, --@ added chop share at full storm
	StormSharpness = 1, --@ added crest pointiness at full storm
	StormSpeed = 1.7, --@ waves and drift run this much faster at full storm
	NormalStrength = 2.6, --@ slope multiplier for glints
	CausticScale = 96, --@ studs per caustic repeat
	CausticWarp = 0.028, --@ texture units of wobble
	CausticFPS = 6, --@ strand breakup updates per second
	TextureSize = 640, --@ px of the animated web
	LineSoftness = 2.1, --@ softer line edges, for a camera close to the water

	Clear = true, --@ see through to the bed wherever the server's survey has reached the client
	GapOpacity = 0.4, --@ how solid the water is between the lines
	LineOpacity = 0.96, --@ how solid the lines are
	Ceiling = true, --@ divers see the web overhead
	ShadeStrength = 0, --@ no drifting colour patches; they would cloud clear water

	Layers = { --@ each is a `Layers` child by name; leave one out to drop it
		Depths = { --@ the water darkening with depth and distance from its banks
			Tile = 200, --@ studs per baked piece
			Step = 8, --@ studs per quad
			SinkShare = 6, --@ how far under the tiles the sheets sort, in `DetailSink`s, so the surface is always drawn over them
			Fade = 0.25, --@ seconds the sheets take to go once the camera is under water
			Sheets = { --@ `Near` where something stands in the water, `Deep` from `Fall` studs out and `Full` studs of water under the sheet
				{ Depth = 2.4, Fall = 70, Full = 14, Near = Color3.fromRGB(52, 214, 214), Deep = Color3.fromRGB(8, 70, 138), NearOpacity = 0.08, DeepOpacity = 0.72 },
				{ Depth = 9, Fall = 46, Full = 18, Near = Color3.fromRGB(28, 176, 200), Deep = Color3.fromRGB(6, 44, 104), NearOpacity = 0.2, DeepOpacity = 0.9 },
				{ Depth = 22, Fall = 30, Full = 16, Near = Color3.fromRGB(20, 140, 184), Deep = Color3.fromRGB(5, 34, 88), NearOpacity = 0.36, DeepOpacity = 0.95 },
			},
		},
		Foam = { --@ white rim where the water meets banks, rocks and posts
			Color = Color3.fromRGB(220, 244, 250),
			TextureSize = 1024, --@ px along the rim, a quarter of it across
			Spacing = 3, --@ studs between the points of the rim
			Least = 8, --@ shortest outline that gets a rim, in studs
			Rounding = 0.45, --@ how far each point eases toward its neighbours
			Rows = { -0.8, 0.4, 1.7, 3.2, 4.8 }, --@ studs out from the bank of each line of points; the first is inside it
			Width = 5.4, --@ studs the picture spans, bank to open water
			Skip = 0.09, --@ share of the picture left out at the bank, where it is solid white
			Repeat = 30, --@ studs along the bank per picture
			Lift = 0.06, --@ studs over the water
			Drift = 0.012, --@ pictures a second it creeps along the bank
			Period = 4.4, --@ seconds per lap
			Swell = 0.3, --@ share of its width it swells and draws back by
			Wave = 7, --@ how quickly the lap's timing changes along the bank
			Piece = 32, --@ points per piece
			Slots = 14, --@ pieces that can lap at once, nearest first; they share one live mesh
			PerFrame = 2, --@ pieces baked per frame while loading
			Near = 170, --@ studs within which a piece may lap
			Rate = 18, --@ times a second each lapping piece is moved
			Sort = 0.5, --@ seconds between looks for the nearest pieces
		},
		Bed = { --@ light wandering over the lake's floor
			Color = Color3.fromRGB(190, 246, 255),
			TextureSize = 512,
			Opacity = 0.6,
			Quads = 24, --@ the patch is this many quads across
			Step = 8, --@ studs per quad
			Ahead = 45, --@ studs ahead of the camera it lies
			Height = 40, --@ studs over the water by which it starts to fade, gone at twice that
			Lift = 0.7, --@ studs over the floor
			Steep = 4, --@ studs of drop round a point past which it gets no light
			Sink = 900, --@ studs under the water its bounds are centred, further than any depth sheet's, so it is drawn before them
			Repeat = 95, --@ studs per picture
			Speed = 1.6, --@ studs a second it drifts
			Wobble = 0.012, --@ pictures it wavers by
			FullSun = 0.5, --@ height of the sun, 0 to 1, that gives full light
		},
		Glints = { --@ sparks of sun on the waves
			Texture = "rbxasset://textures/particles/sparkles_main.dds",
			Color = Color3.fromRGB(255, 250, 226),
			Brightness = 3,
			Points = 24, --@ sparks that can be thrown in one frame
			Rate = 110, --@ sparks a second
			Reach = NumberRange.new(10, 170), --@ studs from the camera
			Height = 70, --@ studs over the water past which there are none
			Size = NumberRange.new(0.35, 0.9),
			Grow = 80, --@ studs of distance that double a spark, so far ones still show
			Lifetime = NumberRange.new(0.25, 0.6),
			Lift = 0.25,
			Clearance = 4, --@ studs clear of anything standing in the water
			UnderSun = 0.7, --@ share thrown under the sun; the rest land anywhere
			Spread = 34, --@ degrees either side of the sun
			HighSun = 0.55, --@ height of the sun, 0 to 1, from which all of the above holds; under it they ease to `LowSun`
			LowSun = { --@ the road a rising or setting sun lays on the water
				Color = Color3.fromRGB(255, 186, 112),
				Spread = 9,
				UnderSun = 0.94,
				Scale = 1.5, --@ times the size of each spark
			},
		},
	},
}
