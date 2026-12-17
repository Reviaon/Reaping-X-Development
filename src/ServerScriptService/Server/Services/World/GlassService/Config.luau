local Types = require("./Types")

return {
	Map = { "World", "Map" }, --@ Under Workspace: where MapService builds maps (each a child named after it)
	Section = 14, --@ Studs of a long box pane broken out round the hit, across and up; the rest of it stays standing (a pane this size or smaller breaks whole; a mesh pane always breaks whole)
	Thinnest = 0.05, --@ Studs under which a leftover strip of a long pane is dropped rather than kept
	Step = 1 / 30, --@ Seconds of a shot's flight each glass check covers
	MaxFlight = 8, --@ Seconds of a shot's flight checked for glass
	Body = { --@ A body hitting glass hard breaks it: a ragdoll launch does (the border throws at 36), a sprint doesn't
		Speed = 32, --@ Studs a second the touching part must be moving at
		Cooldown = 0.2, --@ Seconds before the same pane is checked again for a body
	},
} :: Types.Config
