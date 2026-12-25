export type PuffSettings = {
	Texture: string,
	Count: number,
	Color: ColorSequence,
	Tint: boolean?,
	Size: NumberSequence,
	Transparency: NumberSequence,
	Life: NumberRange,
	Speed: NumberRange,
	Drag: number,
	Spread: number,
	Fall: number?,
	Glow: number,
	Bright: number,
	Facing: Enum.ParticleOrientation?,
	Squash: NumberSequence?,
	Front: number?,
	Flat: boolean?,
}

export type Puff = { Emitter: ParticleEmitter, Count: number, Color: ColorSequence, Tint: boolean }
export type Burst = { Part: BasePart, Puffs: { Puff } }

return {}
