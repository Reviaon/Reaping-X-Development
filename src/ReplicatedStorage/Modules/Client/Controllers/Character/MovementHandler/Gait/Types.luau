export type Direction = "Forward" | "Backward" | "Left" | "Right"

export type Clip = {
	Phase: number,
	Rate: number?,
}

export type Set = { [Direction]: string }

export type Config = {
	Scope: string,
	Keep: number,
	Sides: { From: number, To: number, Stick: number },
	Body: { Share: number, Most: number },
	Clips: { [string]: Clip },
}

export type State = {
	phase: number?,
	at: number?,
}

return {}
