local Types = require("./Types")

return {
	Library = { "Libraries", "PickupLibrary" }, --@ Under ReplicatedStorage; one rule module per kind
	Tag = "PickupPrompt", --@ CollectionService tag on every pickup's prompt
	Anchor = "PickupPrompt", --@ Attachment each prompt sits on
	Attributes = { --@ On the prompt, beside the pickup's details
		Kind = "PickupKind",
		Item = "PickupItem",
	},

	Prompt = { --@ What a kind's rule can override in its own `Prompt`
		Action = "Pick up",
		Reach = 8, --@ Studs
		Hold = 0, --@ Seconds the key is held
	},
} :: Types.Config
