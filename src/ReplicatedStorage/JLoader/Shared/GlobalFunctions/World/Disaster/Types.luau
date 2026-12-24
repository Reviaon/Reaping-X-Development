local EnvironmentTypes = require("@game/ReplicatedStorage/Libraries/EnvironmentLibrary/Types")

export type Definition = EnvironmentTypes.Disaster

export type Plan = {
	Kind: string,
	Sector: string,
	Centre: Vector3,
	Bearing: number,
	Half: number,
	From: number,
	To: number,
	Warn: number,
	Start: number,
	Until: number,
	Seed: number,
}

export type Config = {
	Fresh: number,
	Fray: number,
	Attributes: {
		Kind: string,
		Sector: string,
		Centre: string,
		Bearing: string,
		Half: string,
		From: string,
		To: string,
		Warn: string,
		Start: string,
		Until: string,
		Seed: string,
	},
}

return {}
