--[[@
	**Border config**: the Workspace attributes the server writes the border's plan to
	- The plan is one move: from `From` to `To` studs of radius, and from `Centre` to `CentreTo`, between server times `Start` and `Finish`; a still border has both ends the same
	- **Who it holds:** bodies inside it or within `Escape` studs outside; anyone farther out (the lobby baseplate, Jae) is left alone, isn't stopped and doesn't light it
]]
local Types = require("./Types")

return {
	Escape = 12, --@ Studs outside the shell past which a body is out of the arena (the lobby baseplate) and the border leaves it alone; one that was inside and turns up past this is put back (BorderService)
	Attributes = {
		Active = "Border", --@ True while there's a border
		Centre = "BorderCentre", --@ Vector3: centre when the move starts
		CentreTo = "BorderCentreTo", --@ Vector3: centre when it ends
		From = "BorderFrom", --@ Studs of radius when the move starts
		To = "BorderTo", --@ Studs of radius when it ends
		Start = "BorderStart", --@ Server time the move starts
		Finish = "BorderFinish", --@ Server time it ends
	},
} :: Types.Config
