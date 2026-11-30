export type Pool = {
	Count: number,
	Capacity: number,
	Drawn: number,
	Nocked: boolean,
	Reloading: boolean,
}

export type Shot = {
	Id: string,
	Origin: Vector3,
	Direction: Vector3,
	Speed: number,
	Gravity: Vector3,
	MaxRange: number,
	Model: string?,
	Shooter: Model?,
	FiredAt: number,
	Lodged: boolean?,
	Taken: boolean?,
}

export type PromptSettings = {
	Action: string,
	Object: string,
	Reach: number,
	Slack: number,
	Hold: number,
}

export type Config = {
	Quivers: { string },
	Bag: string,
	Arrows: string,
	ArrowName: string,
	Sway: { Bag: string, Arrow: string },
	PickupFolder: { string },
	Unstickable: { { string } },
	Step: number,
	MaxFlight: number,
	Settle: number,
	Lifetime: number,
	LodgeTime: number,
	DeathDelay: number,
	DropScatter: number,
	DropUp: number,
	DropDepth: number,
	DropLift: number,
	Prompt: PromptSettings,
}

return {}
