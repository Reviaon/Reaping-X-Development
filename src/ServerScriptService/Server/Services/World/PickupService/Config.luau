--[[@
	**Pickup config**: where pickups live, how they lie, and the spots that hold them
	- **Spots:** a Part tagged `Spot.Tag`, with `Kind` and `Item` attributes, and `Respawn` if it refills
	  - Its bottom face is the surface the pickup lies on, and its front is where the pickup points; tilt the part to tilt the pickup
	  - Any other attribute is passed to the kind as a detail (a weapon's `Tier`)
]]
local Types = require("./Types")

return {
	Folder = { "World", "Visuals" }, --@ Under Workspace; arrows and footsteps already ignore it
	Slack = 4, --@ Extra studs past a prompt's reach the server allows for lag

	Lift = 0.05, --@ Studs a placed pickup sits off its surface
	Ground = {
		Ignored = { --@ Under Workspace; nothing in these counts as ground
			{ "World", "Live" },
			{ "World", "Corpses" },
			{ "World", "Visuals" },
		},
		Up = 3, --@ Studs above a point its ground is looked for from
		Depth = 200, --@ Studs down it is looked for
	},

	Spot = {
		Tag = "PickupSpot",
		Kind = "Kind", --@ Attribute: the kind, as in `PickupService.Kinds`
		Item = "Item", --@ Attribute: which of that kind's items
		Respawn = "Respawn", --@ Attribute (optional): seconds after it's taken that it comes back; without it, it doesn't
	},

	Case = {
		Library = { "Libraries", "CaseLibrary" }, --@ Under ReplicatedStorage: one module per case, saying what can come out of it
		Models = { "Storage", "Models", "Cases" }, --@ Under ReplicatedStorage: the model each case lies as
		Holds = { --@ Details that fix what a case gives instead of rolling it; its other details go with it (a weapon's `Tier`)
			Kind = "HoldsKind",
			Item = "HoldsItem",
		},
	},
} :: Types.Config
