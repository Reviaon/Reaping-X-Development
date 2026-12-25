local FallLibrary = require("@game/ReplicatedStorage/Libraries/CharacterLibrary/FallLibrary")
local Puffs = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Effects/Puffs")

export type Limp = {
	Root: BasePart,
	Height: number,
	Down: number,
	Fall: FallLibrary.Fall,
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
	Sound: string,
	Gain: NumberRange,
	Shake: string,
	Shaken: NumberRange,
	Dip: number,
	Dust: DustSettings,
}

return {}
