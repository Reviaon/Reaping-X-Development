--[[@
	**Placement service config**: where put-down things go and how much the server forgives
]]
local Types = require("./Types")

return {
	Owner = "PlacedBy", --@ Attribute on a put-down model: the UserId of who put it there
	Slack = 4, --@ Extra studs of reach the server allows for lag
} :: Types.Config
