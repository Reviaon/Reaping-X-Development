--[[@
	**LargeLake preset**: a big lake drawn with fixed shared tiles, so it costs one tile however wide it is.
	- **Used by:** parts whose `Preset` attribute is `LargeLake`; the part's top rectangle is the water, so fit it to the open water and tuck its edges under the banks.
	- **Swimming:** waves stay within about 1.2 studs of the part's flat top, so swimmers floating there still read as on the surface.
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
	NormalStrength = 2.6, --@ slope multiplier for glints
	CausticScale = 96, --@ studs per caustic repeat
	CausticWarp = 0.028, --@ texture units of wobble
	CausticFPS = 6, --@ strand breakup updates per second
	TextureSize = 512, --@ px of the animated web
}
