export type Config = {
	Source: string,
	Poll: number,
	Slack: number,
	Cooldown: number,
	Burn: {
		Seconds: number,
		Interval: number,
		Damage: number,
		Extra: number,
		Dive: number,
	},
	Spread: { After: number },
	Contact: { Catch: number, Near: number, Again: number },
	Water: number,
}

export type Part = {
	Ends: number,
	Spreads: number?,
}

export type Burning = {
	Humanoid: Humanoid,
	Root: BasePart,
	Parts: { [string]: Part },
	Next: number,
}

export type Lit = {
	Weapon: string,
	Root: BasePart,
	Ends: number,
}

return {}
