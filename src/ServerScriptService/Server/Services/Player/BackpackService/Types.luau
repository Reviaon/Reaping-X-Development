export type Dropped = {
	Folder: { string },
	Name: string,
	Tag: string,
	Group: string,
	Owner: string,
	Arena: string,
	DroppedAt: string,
	Toss: number,
	Lift: number,
	Spin: number,
}

export type Config = {
	Backpacks: { string },
	Default: string,
	Worn: string,
	NameAttribute: string,
	Dropped: Dropped,
}

return {}
