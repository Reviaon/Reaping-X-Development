local Scent = require("../../World/Scent")

export type Stage = "Rest" | "Howl" | "Roam" | "Stop" | "Track"

export type Track = {
	Owner: Model,
	Mark: Scent.Mark,
	Since: number,
	Skips: number,
}

export type Plan = {
	Den: Vector3,
	Stage: Stage,
	Until: number,
	EndsAt: number,
	Lead: any?,
	Goal: Vector3?,
	Way: { Vector3 }?,
	Step: number,
	Seeking: boolean,
	Keen: boolean,
	Lost: number,
	Heading: number,
	Track: Track?,
	Forgotten: { [Model]: number },
	NoseAt: number,
	Spot: Vector3?,
	SpotAt: number,
	Crumbs: { Vector3 },
	PartedAt: number?,
}

return {}
