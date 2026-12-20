export type Config = {
	Asset: { string },
	Start: string,
	Recolor: string,
	Parent: { string },
	Repaint: number,
	Turn: number,
	Linger: number,
	Timeout: number,
}

export type Worn = {
	Part: BasePart,
	Root: BasePart,
	Emitters: { ParticleEmitter },
	Recolors: { ParticleEmitter },
	Beams: { Beam },
	Lift: number,
	Facing: Vector3,
	Color: Color3?,
	Painted: number,
	Began: number,
	Shown: boolean,
	Connection: RBXScriptConnection?,
}

export type Info = {
	Character: Model,
	On: boolean,
}

return {}
