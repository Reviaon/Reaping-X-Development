local Opening = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Opening")

export type Entry = {
	Room: Model,
	Rest: Opening.Rest?,
	Plan: Opening.Plan?,
	Drawn: boolean,
	Connection: RBXScriptConnection?,
}

export type Entries = { [Instance]: Entry }

return {}
