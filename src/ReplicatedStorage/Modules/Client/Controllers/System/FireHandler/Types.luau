local Flames = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Effects/Flames")

export type Part = {
	Flame: Flames.Flame,
	Began: number,
	Ends: number,
}

export type Body = {
	Root: BasePart,
	Humanoid: Humanoid?,
	Bulk: number,
	Parts: { [string]: Part },
	Glow: Flames.Flame?,
	Sound: Sound?,
	Dies: number?,
}

export type Hearth = { Sound: Sound? }

export type Config = {
	Look: string,
	Glow: string,
	Range: number,
	Most: number,
	Linger: number,
	Poll: number,
	Grow: number,
	Least: number,
	Limb: { Volume: number, Margin: number, Amount: Vector2 },
	Bone: { Share: number, Buried: number, Least: number, Most: number },
	Prompt: { Action: string, Object: string, Hold: number, Poll: number },
	Hearths: { Range: number, Most: number, Poll: number },
	Sounds: { Ignite: string, Burn: string, Hearth: string, Out: string, Fade: number },
}

return {}
