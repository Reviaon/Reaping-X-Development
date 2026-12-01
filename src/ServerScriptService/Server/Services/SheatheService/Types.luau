export type Sheathed = {
	Tool: Tool,
	Model: Model,
	Pose: BasePart,
	Key: string,
}

export type Config = {
	Sheathes: { string },
	Weapon: string,
	SlotAttribute: string,
	SwayAttribute: string,
	Sheathed: string,
	Prefix: string,
}

return {}
