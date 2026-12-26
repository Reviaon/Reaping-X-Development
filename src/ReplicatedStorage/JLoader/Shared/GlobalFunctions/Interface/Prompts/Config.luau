local Types = require("./Types")

return {
	Beyond = 9, --@ Studs past a prompt's reach that its empty ring shows from
	Refused = "PromptRefused", --@ CollectionService tag on a prompt this player can't use but is told why
	Attributes = { --@ On such a prompt
		Text = "RefusedText",
		Count = "RefusedCount",
	},
} :: Types.Config
