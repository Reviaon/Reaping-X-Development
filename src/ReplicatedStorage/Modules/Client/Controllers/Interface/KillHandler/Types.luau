local Ink = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Interface/Ink/Types")

export type Notice = {
	Name: string,
	Kind: string,
	Weapon: string?,
	Head: boolean?,
	Distance: number?,
}

export type Banner = {
	Root: Frame,
	Window: Frame,
	Word: Ink.Text,
	Name: Ink.Text,
	Wipe: Frame,
	Line: Frame,
	Unit: number,
	Age: number,
	Slot: number,
	Rise: number,
	Dim: number,
}

export type Config = {
	Screen: { Name: string, Order: number, Reference: number, Least: number },
	Step: string,
	After: number,
	Drop: number,
	Margin: number,
	Alone: number,
	Most: number,
	Text: string,
	Longest: number,
	Size: number,
	Gap: number,
	Looks: { Word: Ink.TextLook, Name: Ink.TextLook },
	Wipe: { Color: Color3, Height: number, Opacity: number, Lead: number, Trail: number },
	Line: { Color: Color3, Drop: number, Thickness: number, Opacity: number, Past: number, Lead: number, Trail: number },
	Hold: number,
	Fade: number,
	Stack: { Step: number, Dim: number, Rate: number },
}

return {}
