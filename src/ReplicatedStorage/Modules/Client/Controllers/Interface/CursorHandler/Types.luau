local Ink = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Interface/Ink/Types")

export type MarkKind = "Hit" | "Head" | "Kill"

export type CursorView = {
	Sight: string,
	Phase: string?,
	Progress: number?,
	Nocked: boolean?,
	Arrows: number?,
	Capacity: number?,
	Steady: boolean?,
}

export type SightFrame = {
	View: CursorView,
	Shown: number,
	Unit: number,
	Delta: number,
	Pressed: boolean,
	Hovering: boolean,
}

export type Sight = {
	Step: (self: any, frame: SightFrame) -> number,
	Kick: ((self: any) -> ())?,
}

export type SightModule = {
	new: (parent: Instance, look: any) -> Sight,
}

export type DotLook = {
	Core: number,
	Rate: number,
	Ring: { From: number, Radius: number, Pressed: number, Thickness: number, Opacity: number },
}

export type DrawLook = {
	Core: number,
	Out: { Rest: number, Drawn: number, Loosed: number },
	Thickness: number,
	Opacity: { Rest: number, Drawn: number, Bare: number },
	Follow: number,
}

export type LimbsLook = DrawLook & {
	Span: { Rest: number, Drawn: number, Bare: number },
}

export type CountLook = {
	Look: Ink.TextLook,
	Icon: Ink.GlyphLook,
	X: number,
	Y: number,
	Gap: number,
	Low: number,
	Hold: number,
	Fade: number,
}

export type BowLook = {
	Limbs: LimbsLook,
	Steady: number,
	Count: CountLook,
}

export type ThrowLook = {
	Limbs: LimbsLook,
	Steady: number,
}

export type WordLook = {
	Text: string,
	Look: Ink.TextLook,
	Opacity: number,
	Drop: number,
	In: number,
	Hold: number,
	Fade: number,
}

export type MarkLook = {
	Color: Color3,
	From: number,
	Length: number,
	Hold: number,
	Fade: number,
}

export type MarksConfig = {
	Angles: { number },
	Thickness: number,
	Edge: number,
	Open: number,
	Settle: number,
	Kinds: { [string]: MarkLook },
	Rank: { [string]: number },
	KillWindow: number,
	Word: WordLook,
	Sounds: { [string]: string },
}

export type CursorConfig = {
	Rest: string,
	Step: string,
	Priority: number,
	Screen: { Name: string, Order: number, Reference: number, Least: number },
	Reveal: number,
	RevealJump: number,
	RevealWindow: number,
	Swap: number,
	HoverEvery: number,
	ConfirmWindow: number,
	Sights: { [string]: any },
	Marks: MarksConfig,
}

export type PendingHit = {
	Weapon: string,
	Point: Vector2?,
	At: number,
}

return {}
