local MapTypes = require("@game/ServerScriptService/Server/Services/World/MapService/Types")

export type Config = {
	Enabled: boolean,
	Attribute: string,
	StreamTimeout: number,
	Settle: number,
}

export type Match = {
	Arena: string,
	Map: string,
}

export type Lineup = MapTypes.Lineup
export type Stand = MapTypes.Stand

return {}
