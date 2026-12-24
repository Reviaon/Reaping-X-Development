export type Rates = {
	Start: number,
	Kick: number,
	Turn: number,
	Brake: number,
}

export type Config = {
	Step: string,
	Wish: string,
	Goal: string,
	Ground: Rates,
	Air: Rates,
	Snap: { [string]: boolean },
	Yield: { [string]: boolean },
	Still: number,
	Blocked: { Share: number, Least: number, After: number },
}

export type State = {
	velocity: Vector3?,
	wish: Vector3,
	blocked: number,
	trove: any,
}

return {}
