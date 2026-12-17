export type Pane = {
	Frame: CFrame,
	Width: number,
	Height: number,
	Thickness: number,
}

export type Look = {
	Color: Color3,
	Material: Enum.Material,
	MaterialVariant: string,
	Transparency: number,
	Reflectance: number,
}

export type Config = {
	Tag: string,
	Variants: { string },
	Flat: number,
	Broken: string,
}

return {}
