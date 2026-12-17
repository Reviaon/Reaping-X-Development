local Types = require("./Types")

return {
	Folder = { "World", "Visuals" }, --@ Under Workspace: where shards are put
	View = 300, --@ Studs from the camera past which a break throws no shards here

	Pattern = { --@ How a pane is cut (Jae: rectangles laid in the glass, large and small): split again and again, finer near the hit
		Small = 0.7, --@ Studs: the most a piece by the hit measures
		Large = 4.5, --@ Studs: the most a piece far from it measures
		Reach = 9, --@ Studs from the hit over which pieces grow from `Small` to `Large`
		Split = NumberRange.new(0.3, 0.7), --@ Where along its side a piece is split, so no two cuts line up
		Most = 70, --@ Most pieces from one break
		Diagonal = 0.45, --@ Share of pieces cut corner to corner into two jagged wedges
		Least = 0.4, --@ Studs: a piece smaller than this either way is never cut diagonally
	},

	Throw = { --@ How the pieces leave the frame
		Carry = 0.35, --@ Share of the hit's velocity the pieces by it carry on with
		Falloff = 5, --@ Studs from the hit over which that carry halves
		Spread = 6, --@ Studs a second of random scatter on every piece
		Out = 4, --@ Studs a second every piece is pushed out of the frame the way the hit was going
		Spin = 12, --@ Radians a second of random tumble at most
		Most = 60, --@ Studs a second no piece goes faster than
	},

	Sound = { --@ One break sound per pane, from the piece nearest the hit, so it falls with the glass (Jae)
		Path = "Environment.GlassBreakSfx", --@ SoundService path: the Sound under Storage.Sounds.Environment (place-only), so its volume and reach are tuned in Studio
		Pitch = NumberRange.new(0.9, 1.1), --@ Its playback speed, picked from the break's seed so every client hears the same
	},
	Material = Enum.Material.Glass, --@ What the pieces are made of (Jae: real glass), whatever the pane's own material; they keep its colour, transparency and reflectance
	Life = NumberRange.new(3.5, 5.5), --@ Seconds a piece lies before it's gone
	Fade = 1, --@ Seconds it fades out over, at the end of its life
	Live = 400, --@ Most pieces at once on this client; the oldest go first
	Group = "Dropped", --@ CollisionService group: they lie on the ground but pass through bodies
} :: Types.Config
