--[[@
	**Placement config**: where placeables are defined and what counts against putting one down
	- A placeable is a module in `Library` plus a Model in `Models`; its entry can override any of `Defaults`
	- The footprint is the model's bounding box, standing on its bottom face
]]
local Types = require("./Types")

return {
	Library = { "Libraries", "PlaceableLibrary" }, --@ Under ReplicatedStorage: one module per placeable
	Models = { "Storage", "Models", "Placeables" }, --@ Under ReplicatedStorage: the models they put down
	Attribute = "Placeable", --@ On a placeable's Tool and on what it put down: which placeable
	Item = "Placeable", --@ The Tool's `GearService.Config.Item` value
	Status = "IsPlacing", --@ Character attribute while one is held; in `StatusLibrary.CombatLock`
	Folder = { "World", "Placed" }, --@ Under Workspace: everything put down, made by the server if missing
	PlacedAt = "PlacedAt", --@ Attribute on what was put down: the server time it was, which clients time its landing from

	Defaults = {
		Range = 10, --@ Studs from the body to the footprint's nearest side
		MaxSlope = 35, --@ Degrees: steepest surface it stands on
		Clearance = 0.4, --@ Studs at the bottom of the footprint left out of the overlap check, for bumps in the ground
		Inset = 0.2, --@ Studs trimmed off each side of the footprint in the overlap check
		Facing = 0, --@ Degrees it turns from its pivot facing away from the camera; 0 turns the tents' doors to the player
		Sink = 0, --@ Studs of its bottom set into the ground
	},

	Snug = 1, --@ Studs under the footprint (past `Clearance`) that ground must be found within

	Ignored = {
		Surface = { { "World", "Live" }, { "World", "Visuals" }, { "World", "Corpses" } }, --@ Under Workspace: never stood on
		Overlap = { { "World", "Visuals" } }, --@ Under Workspace: never in the way
	},
} :: Types.Config
