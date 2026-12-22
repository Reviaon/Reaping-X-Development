local Opening = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Opening")

export type Space = {
	Room: Model,
	Rest: Opening.Rest,
	Raised: boolean,
}

export type Seat = {
	Player: Player,
	Room: Model,
	Rest: Opening.Rest,
	Raised: boolean,
}

export type Rider = Seat & {
	Character: Model,
	Root: BasePart,
	Height: number,
	Back: CFrame,
	Connections: { RBXScriptConnection },
}

export type Scene = {
	Spaces: { Space },
	Seats: { Seat },
	Riders: { Rider },
	Awaiting: { [Player]: boolean },
	Times: Opening.Times,
	Open: boolean,
	Begun: boolean,
	Done: boolean,
	Connections: { RBXScriptConnection },
}

export type Options = {
	Root: Instance?,
	At: { [Player]: Instance }?,
	Await: boolean?,
	Rise: number?,
}

export type Config = {
	OrderAttribute: string,
	Source: string,
	StreamTimeout: number,
	SeatTimeout: number,
	Wait: number,
	Arrive: number,
}

return {}
