local FireTypes = require("@game/ReplicatedStorage/Libraries/FireLibrary/Types")

export type Entry = FireTypes.Entry

export type Flame = {
	Name: string,
	Entry: Entry,
	Root: BasePart | Attachment,
	Emitters: { [string]: ParticleEmitter },
	Light: PointLight?,
	Streaks: { Trail },
	Edges: { Attachment },
	Seed: number,
	Scale: number,
	Amount: number,
	Strength: number,
	Night: number,
	Glow: number,
	Lit: boolean,
	Dies: number?,
	Cools: number?,
	Gone: number?,
	Longest: number,
	On: (BasePart | Bone)?,
	Offset: CFrame,
}

return {}
