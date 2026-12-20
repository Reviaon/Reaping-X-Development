export type Reaching = {
	Joint: Motor6D,
	Target: Vector3,
	Started: number,
}

export type Config = {
	Animation: string,
	Priority: Enum.AnimationPriority,
	Fade: number,
	Speed: number,
	Reach: {
		Torso: string,
		Joint: string,
		Aim: Vector3,
		Across: number,
		From: number,
		Full: number,
		Hold: number,
		Gone: number,
		Weight: number,
	},
}

return {}
