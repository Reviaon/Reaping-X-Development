export type Pool = {
	Count: number,
	Capacity: number,
	Drawn: number,
	Nocked: boolean,
	Reloading: boolean,
}

export type Config = {
	Quivers: { string },
	Bag: string,
	Arrows: string,
	ArrowName: string,
	Sway: { Bag: string, Arrow: string },
	Pickup: string,
	Lifetime: number,
}

return {}
