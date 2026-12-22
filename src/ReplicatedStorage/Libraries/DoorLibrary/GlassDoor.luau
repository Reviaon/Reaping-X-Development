--[[@
	**GlassDoor**: the City's glass office doors; the glass sits off-centre in the frame, toward the hinges
]]
local Types = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Doors/Types")

return {
	Model = "Door", --@ Name of each leaf's model in a map
	Has = { "Door", "Glass" }, --@ Children that model must have
	Hinge = { Toward = "Glass" }, --@ The edge it swings on: the one nearest (`Toward`) or furthest from (`Away`) this child
	Handle = { Along = 0.93, Up = -1.2 }, --@ Where a hand pushes it: share of its width from the hinge, and studs above its middle
	Angle = 90, --@ Degrees it opens, less where something is in the way
	Seconds = 0.8, --@ Seconds it takes to swing
} :: Types.Kind
