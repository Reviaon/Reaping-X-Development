local Types = require("./Types")

return {
	Emitter = "Recolor", --@ Name of the afterimage emitters in a movement effect (the dodge's dashes, the sprint jump's StumbleRunJump); every one is tinted to the body
	Parts = { "Torso", "UpperTorso" }, --@ First part found gives the colour
} :: Types.Config
