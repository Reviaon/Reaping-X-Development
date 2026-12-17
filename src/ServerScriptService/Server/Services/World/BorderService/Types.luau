export type Knock = {
	speed: number,
	duration: number,
	falloff: number,
	rampIn: number,
}

export type Launch = {
	ragdoll: number,
	recovery: number,
	speed: number,
	lift: number,
	spin: number,
}

export type Config = {
	Lift: number,
	Contact: {
		Reach: number,
		Safe: number,
		Poll: number,
		Cooldown: number,
		Damage: number,
		Outside: number,
		Stun: number,
		Launch: Launch,
		Knock: Knock,
	},
}

return {}
