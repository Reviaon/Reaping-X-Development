local Flames = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Effects/Flames")

export type Part = {
	Flame: Flames.Flame,
	Began: number,
	Ends: number,
}

export type Body = {
	Root: BasePart,
	Humanoid: Humanoid?,
	Bulk: number,
	Parts: { [string]: Part },
	Glow: Flames.Flame?,
	Sound: Sound?,
	Dies: number?,
}

export type Hearth = { Sound: Sound? }

export type Drawn = { Flame: Flames.Flame, Fit: Fit?, Began: number, Ends: number, At: Vector3? }

export type Fit = { Share: number, Height: number, Buried: number }

export type Charred = {
	Bush: boolean,
	Size: Vector3,
	Rest: CFrame,
	Look: SurfaceAppearance?,
	Color: Color3,
	Share: number,
}

export type Low = {
	Emitters: { [ParticleEmitter]: NumberSequence },
	Lights: { [Light]: number },
	Height: number,
	Out: boolean,
}

export type Config = {
	Look: string,
	Glow: string,
	Range: number,
	Most: number,
	Linger: number,
	Poll: number,
	Grow: number,
	Least: number,
	Limb: { Volume: number, Margin: number, Amount: Vector2 },
	Bone: { Share: number, Buried: number, Least: number, Most: number },
	Drawn: {
		Range: number,
		Most: number,
		Poll: number,
		Swing: number,
		Grow: number,
		Gain: number,
		Brush: { Loose: Fit, Solid: Fit, Wide: number, Scale: Vector2, Amount: Vector2 },
	},
	Char: {
		Poll: number,
		Step: number,
		Bush: number,
		Left: { Grass: Vector3, Bush: Vector3 },
		Color: Color3,
	},
	Low: { Range: number, Poll: number, Last: number, Least: number, Steps: number, Puff: string },
	Signals: { Most: number, Poll: number, Lift: number, Last: number, Least: number, Near: number, Widest: number, Clear: number, Far: number, Glow: number, Dusk: number },
	Prompt: { Actions: { Arrow: string, Torch: string, Fire: string }, Object: string, Hold: number, Poll: number },
	Hearths: { Range: number, Most: number, Poll: number },
	Sounds: { Ignite: string, Burn: string, Hearth: string, Out: string, Fade: number },
}

return {}
