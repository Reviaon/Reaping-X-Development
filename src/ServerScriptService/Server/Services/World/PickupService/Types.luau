export type Details = { [string]: any }

export type Give = (player: Player, character: Model) -> boolean

export type Offer = {
	Kind: string,
	Item: string,
	Label: string?,
	Details: Details?,
	Lifetime: number?,
	Give: Give,
}

export type Made = {
	Instance: PVInstance,
	Label: string?,
	Details: Details?,
	Give: Give,
}

export type Kind = {
	Items: () -> { string },
	Make: (item: string, details: Details) -> Made?,
}

export type Place = (kind: string, item: string, surface: CFrame, details: Details) -> PVInstance?

export type Config = {
	Folder: { string },
	Slack: number,
	Lift: number,
	Ground: {
		Ignored: { { string } },
		Up: number,
		Depth: number,
	},
	Spot: {
		Tag: string,
		Kind: string,
		Item: string,
		Respawn: string,
	},
	Case: {
		Library: { string },
		Models: { string },
		Holds: { Kind: string, Item: string },
	},
}

return {}
