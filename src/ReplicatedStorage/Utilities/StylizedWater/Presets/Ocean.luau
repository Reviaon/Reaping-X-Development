--[[@
	**Ocean preset**: open sea that follows the camera to the horizon.
	- **Used by:** parts whose `Preset` attribute is `Ocean`, and the Config default.
]]

return {
	Infinite = true, --@ shared tiles around the camera
	TileSize = 192, --@ studs per period
	Resolution = 44, --@ quads per tile edge
	ViewTiles = 5, --@ tile radius around the camera
	WaveHeight = 1.7, --@ studs of noise swell
	WaveDetail = 0.45, --@ second octave share
	WaveSpeed = 7, --@ studs per second
	SwellHeight = 2.1, --@ studs of rolling swell, scaled 0.1-2x by sets
	SwellLength = 64, --@ studs between crests
	SwellSharpness = 1.8, --@ crest pointiness
	NormalStrength = 1.3, --@ slope multiplier for glints
	CausticScale = 96, --@ two seamless repeats per 192-stud tile
	CausticWarp = 0.028, --@ texture units of wobble
	CausticFPS = 8, --@ strand breakup updates per second
	TextureSize = 512, --@ px of the animated web
}
