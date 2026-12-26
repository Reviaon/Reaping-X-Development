export type Offer = {
	Action: string,
	Object: string?,
	Reach: number,
	Hold: number?,
}

export type Refusal = {
	Text: string,
	Count: string?,
}

export type Config = {
	Beyond: number,
	Refused: string,
	Attributes: { Text: string, Count: string },
}

return {}
