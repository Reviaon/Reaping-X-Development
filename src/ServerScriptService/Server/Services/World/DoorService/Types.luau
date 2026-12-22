local DoorTypes = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Doors/Types")

export type Leaf = {
	Model: Model,
	Kind: DoorTypes.Kind,
	Hinge: CFrame,
	Width: number,
	Height: number,
	Angle: number,
	Swings: number,
	Groups: { [BasePart]: string },
}

export type Doorway = {
	Leaf: Leaf,
	Anchor: BasePart,
	Prompt: ProximityPrompt,
	Open: boolean,
	Busy: boolean,
}

export type Config = {
	Map: { string },
	Library: { string },
	Least: number,
	Tight: number,
	Clearance: {
		Step: number,
		Inner: number,
		Outer: number,
		Height: number,
		Thick: number,
		Ignored: { { string } },
	},
	Group: string,
	Bodies: { string },
	Recheck: number,
	Lead: number,
	Prompt: {
		Name: string,
		Label: string,
		Open: string,
		Close: string,
		Reach: number,
		Hold: number,
		Slack: number,
		Along: number,
	},
}

return {}
