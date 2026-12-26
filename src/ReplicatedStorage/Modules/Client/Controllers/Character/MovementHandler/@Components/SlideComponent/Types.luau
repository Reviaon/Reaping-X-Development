export type Reason = "Speed" | "Time" | "Jump" | "Wall" | "Air" | "Water" | "Cancel" | "Release" | "Gone"

export type Clip = {
	Track: string,
	Priority: Enum.AnimationPriority,
	Fade: number,
	Speed: number,
}

export type Held = {
	Attribute: string,
	Suffix: string,
}

export type State = {
	controller: any,
	character: Model,
	humanoid: Humanoid,
	root: BasePart,
	params: RaycastParams,

	velocity: LinearVelocity,
	trove: any,

	direction: Vector3,
	speed: number,
	began: number,
	spent: number,
	grade: number,
	grounded: number,

	windup: AnimationTrack?,
	loop: AnimationTrack?,

	finished: boolean,
	onEnd: ((reason: Reason) -> ())?,
}

return {}
