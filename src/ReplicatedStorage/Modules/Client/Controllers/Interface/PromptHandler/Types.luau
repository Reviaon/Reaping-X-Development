local Ink = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Interface/Ink/Types")

export type Face = {
	Text: string?,
	Image: string?,
	Wide: number?,
}

export type KeyState = {
	Face: Face,
	Open: number,
	Press: number,
	Holds: boolean,
	Progress: number,
	Alpha: number,
	Unit: number,
}

export type Phrase = {
	Text: string,
	Count: string?,
}

export type Frame = {
	Delta: number,
	Now: number,
	Unit: number,
	Camera: Camera,
	Size: Vector2,
	Input: EnumItem,
	Mouse: Vector2?,
	Key: any,
}

export type KeyLook = {
	Near: { Radius: number, Thickness: number, Disc: number },
	Reach: { Radius: number, Thickness: number, Held: number, Disc: number },
	Press: number,
	Track: { Rest: number, Held: number },
	Edge: { Width: number, Opacity: number },
	Ink: Color3,
	Letter: { Look: Ink.TextLook, Lift: number, Press: number },
	Word: number,
	Icon: number,
	Tall: number,
	Worn: { Key: string, Ring: string, KeyBox: number, RingBox: number, KeyPixels: number, RingPixels: number },
}

export type Config = {
	Screen: { Name: string, Order: number, Reference: number, Least: number },
	Step: string,
	Priority: number,
	Most: number,
	Lift: number,
	Clear: Vector2,
	Seconds: { Fade: number, Open: number, Focus: number, Press: number, Unwind: number },
	Drift: number,
	Focus: { Read: number, Over: number, Key: number },
	Sight: { Every: number, Slack: number },
	Refused: { Every: number, Opacity: number },
	Touch: number,
	Key: KeyLook,
	Caption: { Look: Ink.TextLook, Count: Color3, Drop: number, Gap: number, Hold: string },
	Names: { [string]: string },
	Pad: { [string]: string },
	Taps: { Tap: Face, Hold: Face },
}

return {}
