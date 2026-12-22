local EnvironmentTypes = require("@game/ReplicatedStorage/Libraries/EnvironmentLibrary/Types")

export type Wanted = { [string]: EnvironmentTypes.Population }

export type Group = {
	Name: string,
	Anchor: Vector3,
	Zone: string,
	Mobs: { [any]: any },
	LastKillAt: number?,
}

export type Other = {
	X: number,
	Z: number,
	Gap: number,
}

return {}
