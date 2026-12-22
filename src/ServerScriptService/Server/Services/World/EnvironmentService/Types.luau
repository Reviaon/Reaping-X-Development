local EnvironmentTypes = require("@game/ReplicatedStorage/Libraries/EnvironmentLibrary/Types")

export type Config = {
	StartingArena: string?,
	Poll: number,
	WeatherPoll: number,
	Live: { string },
	Shelter: { string },
	ShelterReach: number,
	ExposurePoll: number,
	StatusSource: string,
	Linger: number,
	TrampleTag: string,
	TrampleCell: number,
	TramplePoll: number,
	TrampleRefresh: number,
	TramplePlayers: boolean,
	GrassReach: number,
	BushTag: string,
	Bush: { Tall: number, Wide: number },
	WaterTag: string,
	StrikeHeight: number,
	MapRoot: { string },
	MapLoaded: string,
	WildlifePoll: number,
	WildlifeIgnore: { { string } },
}

export type Plant = { Part: BasePart, Base: Vector3, Key: Vector3, Turn: CFrame, Size: Vector3 }

export type Seat = EnvironmentTypes.Seat
export type Body = EnvironmentTypes.Body

export type Kind = {
	Name: string,
	Def: EnvironmentTypes.Wildlife,
	Running: boolean,
	Groups: { [Group]: boolean },
	SpawnAt: number,
	SwarmAt: number,
	Rng: Random,
}

export type Swarming = {
	Player: Player,
	Character: Model,
	Humanoid: Humanoid,
	EndsAt: number,
	BiteAt: number,
	Bitten: number,
}

export type Group = {
	Kind: Kind,
	Home: Vector3,
	Critters: { [Critter]: boolean },
	Swarm: Swarming?,
	Loose: boolean,
	Leaving: boolean,
}

export type Critter = {
	Id: number,
	Kind: Kind,
	Group: Group,
	Body: Body,
	Model: string,
	ClipSpeed: number,
	ThinkAt: number,
	State: "Fly" | "Land" | "Sit",
	NextPerchAt: number,
	GiveUpAt: number,
	LeaveAt: number?,
	GoneAt: number?,
	Frenzy: boolean,
	ShakenUntil: number,
}

return {}
