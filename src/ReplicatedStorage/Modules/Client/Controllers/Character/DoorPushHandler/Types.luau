export type Side = {
	Joint: string,
	Sign: number,
}

export type Held = {
	Joint: Motor6D,
	Base: CFrame,
	Written: CFrame?,
}

export type Body = {
	Root: Held,
	Hips: { Held },
}

export type Push = {
	Root: BasePart,
	Leaf: Instance,
	Sign: number,
	Arm: Held,
	Body: Body?,
	Started: number,
	Release: number,
	Bearing: number,
	Help: number,
	Pulls: boolean,
	Settled: boolean,
}

export type Config = {
	Torso: string,
	Right: Side,
	Left: Side,
	Out: Vector3,
	Times: {
		In: number,
		Out: number,
		Touch: number,
		Least: number,
		Most: number,
		Return: number,
	},
	Length: number,
	Short: number,
	Stretch: number,
	Across: number,
	Behind: number,
	Past: number,
	Follow: number,
	Pull: {
		Way: Vector3,
		Off: Vector3,
		Seconds: number,
		Nearer: number,
	},
	Body: {
		Joint: string,
		Hips: { string },
		Owner: string,
		Waist: Vector3,
		Easy: NumberRange,
		Turn: number,
		Rate: number,
		Wind: number,
		Drive: number,
		Lean: number,
		Back: number,
		Seconds: number,
	},
	Yields: Enum.AnimationPriority,
}

return {}
