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
	Drops: { number }?,
}

export type SightFrame = {
	View: CursorView,
	Shown: number,
	Unit: number,
	Delta: number,
	Pressed: boolean,
	Hovering: boolean,
}

export type StageFrame = {
	Delta: number,
	Unit: number,
	Point: Vector2,
	Jumped: boolean,
	Locked: boolean,
	Hidden: boolean,
	Pressed: boolean,
	Hovering: boolean,
	Covering: boolean,
}

export type Pose = {
	Radius: number,
	Open: number,
	Opacity: number,
	Gap: number?,
}

export type Span = {
	From: number,
	Lasts: number,
}

export type Sight = {
	Step: (self: any, frame: SightFrame) -> Pose,
	Kick: ((self: any) -> ())?,
}

export type SightModule = {
	new: (parent: Instance, look: any) -> Sight,
}

export type HeadLook = {
	Image: string,
	Size: Vector2,
	Tip: Vector2,
	Over: number,
	Pressed: number,
	Least: number,
	Small: number,
	Rate: number,
}

export type HeadFrame = {
	Shown: number,
	Unit: number,
	Delta: number,
	Pressed: boolean,
	Hovering: boolean,
}

export type ScopeStroke = {
	Line: UIStroke,
	Sweep: UIGradient,
}

export type ScopeLook = {
	Thickness: number,
	Shade: { { Width: number, Opacity: number } },
	Whole: number,
	Half: number,
	Fade: number,
	Wear: { number },
	Small: number,
	Notice: number,
	GapFade: number,
	GapNotice: number,
	Hidden: number,
}

export type SliverLook = {
	Wear: { number },
	Shade: { { Width: number, Opacity: number } },
	Hidden: number,
}

export type LockLook = {
	Rest: Pose,
	Over: Pose,
	Pressed: Pose,
	Rate: number,
}

export type DrawLook = {
	Rest: Pose,
	Aim: Pose,
	Ready: Pose,
	Loosed: Pose,
	Bare: number,
	Snap: { From: number, Share: number },
	Follow: number,
}

export type CountLook = {
	Look: Ink.TextLook,
	Image: string,
	Size: number,
	Least: number,
	X: number,
	Y: number,
	Gap: number,
	Low: number,
	Hold: number,
	Fade: number,
}

export type RailLook = {
	Thickness: number,
	Dim: number,
	Dot: number,
	Arm: number,
	ArmGap: number,
	ArmLift: number,
	Marks: { { Width: number, Height: number } },
	Small: number,
	Clear: number,
	ClearFade: number,
	Fall: number,
	Follow: number,
	DotIn: Span,
	ArmsIn: Span,
	MarksFrom: number,
	MarksEvery: number,
	MarksLast: number,
	ReadyIn: Span,
}

export type RailStand = {
	Pull: number,
	Push: number,
	Radius: number,
	Unit: number,
	Delta: number,
	Alpha: number,
}

export type BowLook = {
	Rest: Pose,
	Cup: Pose,
	Ready: Pose,
	Loosed: Pose,
	CupIn: Span,
	Bare: number,
	Steady: number,
	Kick: number,
	Track: number,
	Back: number,
	Follow: number,
	Rail: RailLook,
	Count: CountLook,
}

export type ThrowLook = {
	Draw: DrawLook,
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
	Image: string,
	Size: Vector2,
	Long: number,
	Thick: number,
	Least: number,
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
	Head: HeadLook,
	Scope: ScopeLook,
	Sliver: SliverLook,
	Aiming: { [string]: boolean },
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
