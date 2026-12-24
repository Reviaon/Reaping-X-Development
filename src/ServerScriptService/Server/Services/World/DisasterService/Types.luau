local DisasterTypes = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Disaster/Types")

export type Definition = DisasterTypes.Definition
export type Plan = DisasterTypes.Plan

export type Sector = {
	Name: string,
	Centre: Vector3,
	Bearing: number,
	Half: number,
}

export type Kind = {
	Ready: (() -> ())?,
	Begin: ((plan: Plan, definition: Definition, map: Instance) -> ())?,
	Step: ((plan: Plan, definition: Definition, now: number) -> ())?,
	End: (() -> ())?,
	Restore: (() -> ())?,
}

export type Config = {
	Poll: number,
	Retry: number,
	Shell: number,
	Empty: number,
}

return {}
