local Types = require("./Types")

return {
	Asset = { "Storage", "Particles", "MovementVFX", "SlideDust" }, --@ Under ReplicatedStorage; the part is laid under the slider for the whole slide
	Start = "start", --@ Attachment at the part's front on its floor face; it lands on the floor under the body, facing the way the slide goes
	Recolor = "Recolor", --@ Emitters with this name take the colour of the floor under the body (FootstepHandler's `Ground`: the part colour times its texture's measured colour)
	Parent = { "World", "Visuals" }, --@ Under Workspace

	Repaint = 0.1, --@ Seconds between floor colour checks
	Turn = 1, --@ Flat studs/s the body must move for the dust to turn with it; slower keeps the last facing
	Linger = 1.6, --@ Seconds a finished slide's dust stays so its last particles play out (the longest Recolor lives 1.5)
	Timeout = 30, --@ Seconds a slide's dust stays at most if its stop never arrives; a long slope keeps one going
} :: Types.Config
