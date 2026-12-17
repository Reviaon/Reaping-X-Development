--[[@
	**Gates config**: the tag and attributes the server writes a gate's opening to
	- One opening per gate: from `From` it rises `Rise` studs over `Seconds` seconds from server time `Start`, fading out over the last `Fade` share of the rise
]]
local Types = require("./Types")

return {
	Tag = "Gate", --@ CollectionService tag on every gate the server has planned
	Attributes = {
		From = "GateFrom", --@ CFrame: the gate's pivot when shut
		Start = "GateStart", --@ Server time it starts opening
		Rise = "GateRise", --@ Studs it rises
		Seconds = "GateSeconds", --@ Seconds the rise takes
		Fade = "GateFade", --@ Share of the rise, at its end, over which it fades out
		Shown = "GateShown", --@ On each of its parts (server): its Transparency when shut, so a reused map shuts it as it was
		Solid = "GateSolid", --@ The same for CanCollide
	},
	Settle = 0.5, --@ Seconds a client keeps drawing an opening after it ends, before leaving the gate to the server's open state
} :: Types.Config
