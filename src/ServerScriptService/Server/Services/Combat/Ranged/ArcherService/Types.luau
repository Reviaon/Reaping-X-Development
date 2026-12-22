export type Mode = {
	Passes: { Vector2 },
	Harmless: boolean,
	Lit: boolean?,
}

export type Config = {
	Attribute: string,
	Default: string,
	Weapon: string,
	Range: number,
	Hold: number,
	Blocked: number,
	Shoulder: number,
	Muzzle: Vector3,
	Yaw: number,
	Pitch: number,
	Responsiveness: number,
	Facing: string,
	Modes: { [string]: Mode },
}

export type Phase = "Idle" | "Drawing" | "Holding" | "Firing" | "Reloading"

export type Archer = {
	Model: Model,
	Root: BasePart,
	Humanoid: Humanoid,
	Mode: Mode,
	Weapon: string,
	Phase: Phase,
	Ends: number,
	Pass: number,
	Pitch: number,
	Armed: boolean,
	Tracks: { [string]: AnimationTrack },
}

return {}
