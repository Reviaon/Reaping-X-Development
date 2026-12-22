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
		Roll: number,
	},
	Spread: { After: number },
	Grip: { Parts: number, Every: number, Keep: number },
	Engulf: {
		Status: string,
		Seconds: number,
		Ragdoll: number,
		Stagger: { speed: number, lift: number, spin: number },
		Soot: number,
	},
	Contact: { Catch: number, Each: number, Near: number, Again: number },
	Touch: { Reach: number, Bone: number, Near: number, After: number, Safe: number },
	Held: { Touch: number, Radius: number, Again: number, Swing: number, Soak: number },
	Brush: {
		Tag: string,
		Seconds: { Grass: number, Bush: number },
		Vary: number,
		After: number,
		Chance: number,
		Fade: number,
		Each: number,
		Generations: number,
		Most: number,
		Half: { Grass: number, Bush: number },
		Gap: number,
		Rise: number,
		Wind: number,
		Slow: number,
		Stood: number,
		Soak: number,
	},
	Shots: { Step: number, Longest: number, Clear: number, Inner: number, Apart: number },
	Weather: { Every: number, Body: number, Gust: number, Calm: number },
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
	Grips: number?,
	Engulfed: boolean,
	By: Model?,
}

export type Fuel = {
	Seconds: number,
	Wick: Attachment?,
}

export type Lit = {
	Weapon: string,
	Root: BasePart,
	Ends: number,
	Wick: Attachment?,
	Soaked: number,
}

export type Alight = {
	By: Model?,
	Generation: number,
	Ends: number,
	Spreads: number?,
	Soaked: number,
}

export type Burnt = { Tag: string, Collides: boolean }

export type Hearth = {
	Soaked: number,
	Calm: number?,
	Quiet: { Instance },
}

export type Air = { Rain: number, Gust: number }

return {}
