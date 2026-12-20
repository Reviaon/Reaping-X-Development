--[[@
	**Lake preset**: calm water fitted to its tagged part (Block or upright Cylinder).
	- **Used by:** parts whose `Preset` attribute is `Lake`.
]]

return {
	Infinite = false, --@ fit the part
	TileSize = 128, --@ studs per period
	Resolution = 40, --@ quads per tile edge
	WaveHeight = 0.35, --@ studs
	WaveDetail = 0.5, --@ second octave share
	WaveSpeed = 3, --@ studs per second
	NormalStrength = 2.6, --@ slope multiplier for glints
	CausticScale = 24, --@ studs per caustic repeat
	CausticSpeed = 1, --@ studs per second
	CausticWarpScale = 2, --@ wobble repeats per tile
}

