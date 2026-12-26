local Types = require("./Types")

return {
	Floor = 5, --@ Studs under the root there must be something solid,
	Stood = 1.8, --@ and at least this many, unless the body is limp: the root of one on its feet is 3 over the ground
	Look = 0.5, --@ within this many seconds of the fall ending. With nothing there it was moved or held, not landed
	Deep = 4.4, --@ Studs of water over that floor that break any fall: the depth a swim starts at (`SwimHandler`'s `StandColumn` + `StandMargin`)
	Early = 0.5, --@ Seconds before the landing is seen here that a roll out of it may have been reported,
	Settle = 0.1, --@ and after. The report and the movement come by different roads
	Timeout = 10, --@ Seconds a new body's root is waited for
	Held = { InOpening = true, InPairScene = true }, --@ Statuses under which a scene is moving the body
	MobAttribute = "Mob", --@ Attribute MobService puts on a mob's model

	Limp = {
		Ignore = { "Live", "Corpses", "Visuals" }, --@ Under Workspace.World: never the ground
		Lead = 0.15, --@ Seconds short of the ground a body is let go,
		Behind = 0.2, --@ and for a player this much sooner: the server's copy of them trails their own, and the word takes a few frames to act on
		Ping = 0.3, --@ and their ping on top, up to this
		Soles = 3, --@ Studs from the root to the ground, standing
		Slack = 0.6, --@ Seconds past the landing it worked out that it stays limp; the landing itself then says how long
		Down = NumberRange.new(1.6, 3), --@ Seconds it lies there, from a fall of `FallLibrary.Limp` studs to one just short of `Deadly`
		Gravity = 1, --@ Share of gravity it falls the rest of the way with (a knocked down body's own is 0.55, which would hang in the air)
	},
} :: Types.Config
