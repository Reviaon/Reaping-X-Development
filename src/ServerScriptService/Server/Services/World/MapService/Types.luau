export type Config = {
	Source: { string },
	Target: { string },
	CellSize: number,
	StepTime: number,
	FocusAttribute: string,
	LoadedAttribute: string,
	Slot: string,
	Anchor: { string },
	Stand: string,
	First: { string },
	OrderAttribute: string,
	RingRadius: number,
	RingSlots: number,
	Apart: number,
}

export type Stand = {
	Index: number,
	Platform: PVInstance,
	Marker: BasePart?,
	Position: Vector3,
	Facing: CFrame,
	Order: number?,
}

export type Seat = {
	Stand: Stand,
	Slot: number,
}

export type Lineup = {
	Stands: { Stand },
	Seats: { [Player]: Seat },
	Warned: boolean,

	Take: (self: Lineup, player: Player) -> Seat?,
	Fill: (self: Lineup, players: { Player }) -> (),
	Leave: (self: Lineup, player: Player) -> (),
	Occupants: (self: Lineup, stand: Stand) -> { Player },
	Spot: (self: Lineup, player: Player, character: Model) -> CFrame?,
}

export type Unit = {
	Instance: Instance,
	Parent: Instance,
	Weight: number,
}

export type Plan = {
	Folders: { Instance },
	First: { Unit },
	Loose: { Unit },
	Cells: { { Unit } },
	Total: number,
}

export type Build = {
	Name: string,
	Root: Instance,
	Clones: { Instance },
}

return {}
