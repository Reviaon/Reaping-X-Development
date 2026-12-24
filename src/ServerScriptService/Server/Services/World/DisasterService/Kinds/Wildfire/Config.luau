return {
	Plants = { "WindGrass", "WindFoliage" }, --@ Tags on what burns down
	Leaves = "WindTree", --@ Tag on canopy, which only blackens
	Each = 14, --@ Most of either a step (a tenth of a second)
	Batch = 2500, --@ Looked at in a frame, as it starts
	Leaf = Color3.fromRGB(38, 32, 29), --@ Canopy the fire has been through
	Shade = 0.24, --@ How much lighter or darker one leaf can be than that
	Reach = 9, --@ Studs over the ground a body's middle can be and still be in the flames
	Ground = { "World", "Map" }, --@ What counts as ground
}
