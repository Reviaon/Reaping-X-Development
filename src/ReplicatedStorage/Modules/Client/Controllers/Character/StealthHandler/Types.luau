export type Icon = {
	Image: string,
	Fallback: string,
	Size: number,
	Height: number,
	Color: Color3,
	Transparency: number,
}

export type Clothing = {
	Container: string,
	ShowLimb: string,
	Limbs: { string },
}

export type Config = {
	Self: number,
	Covered: number,
	Others: number,
	Clothing: Clothing,
	Fade: number,
	Toggles: { string },
	Icon: Icon,
}

export type Faded = {
	Wanted: number,
	Set: number,
}

export type Switched = {
	Wanted: boolean,
}

export type Peak = number | (Instance) -> (number, boolean)

export type Veiled = {
	Model: Model,
	Peak: Peak,
	Amount: number,
	Target: number,
	Hide: boolean,
	Parts: { [Instance]: Faded },
	Toggles: { [Instance]: Switched },
	Connections: { RBXScriptConnection },
}

return {}
