local Prompts = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Interface/Prompts/Types")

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

export type Refusal = Prompts.Refusal

export type Rule = {
	Prompt: PromptOverrides?,
	Watch: { string }?,
	Allowed: ((player: Player, offer: Instance) -> boolean)?,
	Refusal: ((player: Player, offer: Instance) -> Refusal?)?,
}

export type Content = {
	Kind: string,
	Item: string?,
	Weight: number?,
	Details: { [string]: any }?,
	Roll: { [string]: { [any]: number } }?,
}

export type Case = {
	Label: string?,
	Model: string?,
	Contents: { Content },
}

export type Config = {
	Library: { string },
	Tag: string,
	Anchor: string,
	Attributes: { Kind: string, Item: string },
	Prompt: Prompt,
}

return {}
