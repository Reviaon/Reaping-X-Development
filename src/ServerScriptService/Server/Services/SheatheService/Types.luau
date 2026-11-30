export type Sheathed = {
	Tool: Tool,
	Model: Model,
	Pose: BasePart,
	Key: string,
}

export type Config = {
	Sheathes: { string },
	Rigs: { string },
	Weapon: string,
	SlotAttribute: string,
	SwayAttribute: string,
	Sheathed: string,
	Prefix: string,
	OffsetAttribute: string,
	Limbs: { [string]: boolean },
	Kept: { string },
}

return {}
