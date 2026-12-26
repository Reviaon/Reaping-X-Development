export type Angles = { Forward: number, Back: number, Side: number }

export type Config = {
	Joint: string,
	Cruise: Angles,
	Push: Angles,
	Limit: Angles,
	FullSpeed: number,
	FullAccel: number,
	AccelRate: number,
	Frequency: number,
	Damper: number,
	TurnRate: number,
	TeleportDistance: number,
	RestEpsilon: number,
	UprightStatuses: { string },
	OwnerAttribute: string,
	UprightDuringImpulse: boolean,
	Peek: {
		Scope: string,
		Attribute: string,
		Hips: { string },
		Pivot: Vector3,
		Tilt: number,
		Sink: number,
		Rate: number,
		Still: number,
		Snap: { string },
	},
	Others: { Range: number, LeastRange: number, Rescan: number, Least: number, Most: number, TurnUnder: number, Upright: { string } },
}

export type Hip = { Joint: Motor6D, Rest: CFrame }

export type Body = {
	Character: Model,
	Root: BasePart,
	Humanoid: Humanoid,
	Joint: Motor6D,
	Rest: CFrame,
	Position: Vector3,
	Velocity: Vector3,
	Accel: Vector3,
	Pitch: number,
	PitchSpeed: number,
	Side: number,
	SideSpeed: number,
	Turn: number,
	Rested: boolean,
	Peek: number,
	Hips: { Hip },
	Direction: any,
}

return {}
