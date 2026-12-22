--[[@
	**Door config**: which doors open, how far, and the prompt on them
	- **Kinds** are modules in `Libraries/DoorLibrary`; each says which models in a map are its doors and which edge they swing on
]]
local Types = require("./Types")

return {
	Map = { "World", "Map" }, --@ Under Workspace: where MapService builds maps (each a child named after it)
	Library = { "Libraries", "DoorLibrary" }, --@ Under ReplicatedStorage: one module per kind of door

	Least = 60, --@ Degrees a door must be able to open away from whoever opens it; with less room it opens toward them if there's more there
	Tight = 20, --@ Degrees under which a door is blocked and stays shut

	Clearance = { --@ How the room to swing is measured: a panel turned step by step until it touches something solid
		Step = 10, --@ Degrees between checks
		Inner = 0.4, --@ Share of the leaf's width, from the hinge, left out: it turns inside its own frame there
		Outer = 0.9, --@ Share of the leaf's width checked out to
		Height = 0.6, --@ Share of the leaf's height checked, about its middle, so floors and lintels don't count
		Thick = 0.3, --@ Studs thick the panel is
		Ignored = { --@ Under Workspace; nothing in these blocks a door
			{ "World", "Live" },
			{ "World", "Corpses" },
			{ "World", "Visuals" },
		},
	},

	Group = "Swinging", --@ CollisionService group a leaf is in while it swings: it passes through bodies
	Bodies = { "World", "Live" }, --@ Under Workspace: bodies a leaf waits to be clear of before it's solid again
	Recheck = 0.2, --@ Seconds between checks that nobody is standing in a leaf

	Lead = 0.12, --@ Seconds from the prompt until the door moves, so the hand pushing it gets there first

	Prompt = {
		Name = "DoorPrompt", --@ The invisible part on the leaf holding the prompt
		Label = "Door", --@ What it's called, unless its kind has a `Label`
		Open = "Open",
		Close = "Close",
		Reach = 8, --@ Studs
		Hold = 0, --@ Seconds the key is held
		Slack = 4, --@ Extra studs past `Reach` the server allows for lag
		Along = 0.6, --@ Share of the leaf's width from the hinge the prompt sits at; it moves with the leaf, so the nearest one is the nearest leaf
	},
} :: Types.Config
