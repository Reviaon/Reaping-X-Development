local FallLibrary = require("@game/ReplicatedStorage/Libraries/CharacterLibrary/FallLibrary")

export type Body = {
	Root: BasePart,
	Fall: FallLibrary.Fall,
	Fallen: number,
	At: number,
}

export type Falling = (character: Model, root: BasePart, down: number, top: number) -> ()
export type Landed = (character: Model, fallen: number, floor: Vector3) -> ()

export type Limp = {
	Ignore: { string },
	Lead: number,
	Behind: number,
	Ping: number,
	Soles: number,
	Slack: number,
	Down: NumberRange,
	Gravity: number,
}

export type Config = {
	Floor: number,
	Stood: number,
	Look: number,
	Deep: number,
	Early: number,
	Settle: number,
	Timeout: number,
	Held: { [string]: boolean },
	MobAttribute: string,
	Limp: Limp,
}

return {}
