export type Time = {
	From: number,
	To: number,
	Order: number,
}

export type Timed<T> = T | { [string]: T }

export type Layer = {
	Lighting: string?,
	Sounds: Timed<string>?,
	Visuals: Timed<{ string }>?,
	Swarms: Timed<{ string }>?,
	Wildlife: Timed<{ string }>?,
}

export type Swarm = {
	Asset: string,
	ClearOnly: boolean,
	Bunches: number,
	Least: number,
	BunchSize: NumberRange,
	BunchRadius: number,
	BunchHeight: NumberRange,
	SpawnNear: number,
	SpawnFar: number,
	RecallDistance: number,
	FadeTime: number,
	FloatRadius: number,
	FloatSpeed: number,
	EmitInterval: NumberRange,
	EmitTime: number,
	EmitRange: number,
	EmitBrightness: number,
	EmitIdle: number,
	ScatterDistance: number,
	ScatterStrength: number,
	ScatterSpeed: number,
	ScatterReturn: number,
	Travellers: number,
	TravelSpeed: NumberRange,
	TravelLife: NumberRange,
	TravelFade: number,
	TravelNear: number,
	TravelFar: number,
	TravelHeight: NumberRange,
	TravelOffset: NumberRange,
	TravelWander: number,
	ClearRadius: number,
	ClearTries: number,
	TravelClearEvery: number,
	GroundHeight: number,
	GroundDepth: number,
}

export type Flight = {
	Speed: number,
	Turn: number,
	Wander: number,
	Height: NumberRange,
	Climb: number,
	Drop: number,
	Bob: number,
	BobRate: number,
	Weave: number,
	Arrive: number,
}

export type PerchSpot = {
	Part: string,
	Offset: Vector3,
}

export type Perch = {
	Every: NumberRange,
	Reach: number,
	Climb: number,
	Ground: { string },
	PlayerReach: number,
	Players: number,
	Bark: number,
	BarkMaterials: { [string]: boolean },
	Sit: NumberRange,
	Startle: number,
	Shy: number,
	LandSpeed: number,
	Slope: number,
	Lift: number,
	GiveUp: number,
	Spots: { PerchSpot },
}

export type Swarming = {
	Every: NumberRange,
	Chance: number,
	Size: NumberRange,
	From: NumberRange,
	Ahead: number,
	Speed: number,
	Reach: number,
	Last: NumberRange,
	Bite: number,
	Damage: number,
	MostBite: number,
	Frenzy: number,
	Shake: number,
	ShakeShare: number,
	Return: NumberRange,
	Swat: number,
	Ends: { string },
	Scatter: number,
	ScatterTime: NumberRange,
	Parts: { [string]: number },
}

export type Wildlife = {
	Models: { [string]: number },
	Animations: { Fly: string, Sit: string },
	ClipSpeed: NumberRange,
	ClearOnly: boolean,
	Group: NumberRange,
	Groups: number,
	Cap: number,
	Show: number,
	Anchors: { [string]: number },
	AnchorCell: number,
	AnchorSpread: number,
	Anywhere: number,
	SpawnNear: number,
	SpawnFar: number,
	SpawnTries: number,
	SpawnEvery: number,
	Recall: number,
	Fade: number,
	FacingTurn: number,
	Think: number,
	GroundHeight: number,
	GroundDepth: number,
	Flight: Flight,
	Perch: Perch,
	Swarm: Swarming?,
}

export type Seat = {
	Part: BasePart,
	Offset: CFrame,
	Character: Model?,
}

export type Body = {
	Position: Vector3,
	Velocity: Vector3,
	Heading: Vector3,
	Goal: Vector3?,
	GoalSpeed: number,
	Follow: Seat?,
	Seat: Seat?,
	SeatLast: Vector3?,
	Sitting: boolean,
	Time: number,
	Seed: number,
}

export type Schedule = {
	Pool: { [string]: number },
	Interval: number,
	Chance: number,
	Start: string?,
}

export type Wind = {
	Speed: number?,
	Power: number?,
	Direction: Vector3?,
	Gust: number?,
	Sway: number?,
}

export type Carried = {
	Images: { string },
	From: { string }?,
	Ground: { [Enum.Material]: boolean }?,
	Tufts: number?,
	Burst: NumberRange?,
	Lift: number,
	Open: boolean,
	Colors: { Color3 },
	Sunlit: { Color: Color3, Share: number }?,
	Size: NumberRange,
	Rate: number,
	Calm: number,
	Fall: number,
	Loft: number,
	Spin: number,
	Relift: number,
	Life: NumberRange,
	Stay: number,
	Most: number,
	Aloft: NumberRange?,
}

export type Sky = {
	Cover: number?,
	Density: number?,
	Color: Color3?,
	Wind: Wind?,
}

export type Habitat = {
	Zones: string,
	Margin: number,
	Keep: number,
}

export type Cover = {
	Tags: { [string]: number },
	Share: number,
	Spread: number,
	Out: NumberRange?,
	Open: number?,
}

export type Border = {
	Radius: number,
}

export type Feature = {
	Kind: string,
	On: string,
	Path: { string },
	Settings: { [string]: any }?,
}

export type Population = {
	Near: number,
	Most: number,
	Range: NumberRange,
	Every: number,
	Apart: number?,
	Cover: Cover?,
}

export type Scattered = {
	Each: NumberRange,
	Near: { string },
	Reach: NumberRange,
	Loose: number,
}

export type Shelter = {
	Path: { string },
	Share: number,
	Without: { string }?,
}

export type Disaster = {
	Warn: number,
	Speed: number,
	Last: number,
	Settle: number,
	Lead: number,
	Length: NumberRange,
	Ragged: number,
	Grain: number,
	Bow: number,
	Dry: boolean?,
	Flee: { Before: number, Across: number },
}

export type Disasters = {
	Zones: string,
	Pool: { [string]: number },
	First: NumberRange,
	Gap: NumberRange,
	Refuge: number,
	Edge: number,
	Turn: number,
}

export type Arena = Layer & {
	Map: string?,
	Lighting: string,
	DayLength: number,
	StartHour: number,
	Sky: Sky?,
	Weather: Schedule?,
	Habitat: Habitat?,
	Mobs: Timed<{ [string]: Population }>?,
	Border: Border?,
	Supplies: { [string]: Scattered }?,
	Features: { [string]: Feature }?,
	Disasters: Disasters?,
	Adrift: { string }?,
	Shelters: { [string]: Shelter }?,
}

export type Strikes = {
	Every: { number },
	Radius: number,
	Near: number,
}

export type Weather = Layer & {
	Effects: { [string]: { [string]: any } }?,
	Body: string?,
	Douses: number?,
	Duck: number?,
	Sky: Sky?,
	Strikes: Strikes?,
	Times: { string }?,
	Duration: { number },
}

export type Zone = Layer & {
	Priority: number?,
}

export type Overlay = {
	Lighting: string?,
	Sounds: string?,
	Muffle: boolean?,
	Fade: number?,
	SoundIn: number?,
	SoundOut: number?,
}

export type Trample = {
	Speed: number,
	Footprint: number,
	Height: number,
	Reach: number,
}

export type Attributes = {
	Arena: string,
	Time: string,
	Epoch: string,
	Length: string,
	ZoneTag: string,
	Zone: string,
	Weather: string,
	WeatherStart: string,
	WeatherEnd: string,
	Weathered: string,
	Trampled: string,
	WindSpeed: string,
	WindPower: string,
	WindDirection: string,
}

return {}
