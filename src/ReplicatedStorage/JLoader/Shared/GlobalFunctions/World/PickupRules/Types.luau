export type Prompt = {
	Action: string,
	Reach: number,
	Hold: number,
}

export type PromptOverrides = {
	Action: string?,
	Reach: number?,
	Hold: number?,
}

export type Rule = {
	Prompt: PromptOverrides?,
	Watch: { string }?,
	Allowed: ((player: Player, offer: Instance) -> boolean)?,
}

export type Config = {
	Library: { string },
	Tag: string,
	Anchor: string,
	Attributes: { Kind: string, Item: string },
	Prompt: Prompt,
}

return {}
