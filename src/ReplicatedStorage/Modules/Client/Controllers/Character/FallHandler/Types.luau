local FallLibrary = require("@game/ReplicatedStorage/Libraries/CharacterLibrary/FallLibrary")
local Puffs = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Effects/Puffs")

export type Limp = {
	Root: BasePart,
	Height: number,
	Down: number,
	Fall: FallLibrary.Fall,
	Again: number,
}

export type Faller = {
	Root: BasePart,
	Height: number,
	Down: number,
	Sound: Sound?,
	Volume: number,
	Speed: number,
}

export type RushSettings = {
	Sound: string,
	From: number,
	Speed: NumberRange,
	Gain: number,
	Rate: NumberRange,
	Fade: number,
	Moved: number,
	Barred: { string },
}

export type DustSettings = {
	Range: number,
	Soil: { [Enum.Material]: Color3 },
	Pale: number,
	Least: number,
	Over: number,
	Spokes: number,
	Tilt: number,
	Out: { Puffs.PuffSettings },
	Up: { Puffs.PuffSettings },
}

export type Config = {
	Smooth: number,
	Body: { string },
	Gain: NumberRange,
	Light: { Speed: NumberRange, Gain: NumberRange },
	Again: number,
	Shake: string,
	Shaken: NumberRange,
	Dip: number,
	Rush: RushSettings,
	Dust: DustSettings,
}

return {}
