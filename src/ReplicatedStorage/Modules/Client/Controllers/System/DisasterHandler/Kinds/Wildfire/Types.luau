local Flames = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Effects/Flames")

export type Grid = {
	Cell: number,
	Near: number,
	Range: number,
	Most: number,
	Lift: number,
	Late: number,
}

export type Layer = Grid & {
	Look: string,
	Size: Vector3?,
	Scale: NumberRange?,
	Leaves: boolean?,
	Glow: boolean?,
}

export type Spot = {
	Key: string,
	At: number,
	Ground: Vector3?,
	X: number,
	Z: number,
	Away: number,
}

export type Lit = {
	Flame: Flames.Flame,
	Spot: Spot,
	Began: number,
}

export type Config = {
	Layers: { [string]: Layer },
	Glow: Grid & {
		Lights: number,
		Color: Color3,
		Reach: number,
		Brightness: number,
		Flicker: number,
		Pace: number,
		Follow: number,
		Hop: number,
		Fade: number,
	},
	Jitter: number,
	Grow: number,
	Ground: { Up: number, Down: number, Folder: { string }, Through: { string }, Tries: number, Skip: number },
	Roar: { Start: string, Fresh: number, Sounds: { string }, Layers: { string }, Follow: number, Into: number, FadeIn: number, FadeOut: number },
}

return {}
