export type Payload = {
	Effect: string,
	Method: string?,
	Info: { [string]: any },
	SkipSender: boolean?,
}

export type Field = "Text" | "Flag" | NumberRange | { Longest: number }

export type Rule = {
	Anchor: "Character" | "Position",
	Method: string?,
	AnyMethod: boolean?,
	Morph: boolean?,
	Fields: { [string]: Field },
}

export type Bucket = { Left: number, At: number }

export type Config = {
	Rate: { PerSecond: number, Burst: number },
	Distance: number,
	Warnings: number,
	Text: number,
	Library: { string },
	Effects: { [string]: Rule },
	Folders: { [string]: Rule },
}

return {}
