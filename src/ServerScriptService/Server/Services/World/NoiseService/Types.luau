export type Kind = {
	Kept: number,
	Every: number?,
	Adds: number?,
	Alone: number?,
}

export type Noise = {
	Kind: string,
	Source: Model?,
	Position: Vector3,
	Loudness: number,
	At: number,
}

export type Racket = {
	Hold: number,
	Fades: number,
}

export type Feet = {
	Poll: number,
	Run: { From: number, Full: number, Most: number },
	Fall: { From: number, Full: number, Most: number, Caught: number },
	Soles: Vector3,
}

export type Fight = {
	Reach: number,
	Swing: number,
	Blow: number,
	Heavy: number,
}

export type Config = {
	Merge: number,
	Racket: Racket,
	Feet: Feet,
	Fight: Fight,
}

return {}
