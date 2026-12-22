export type Kind = "Player" | "Dummy" | "Mob"

export type Strike = {
	Weapon: string?,
	Alive: boolean?,
}

export type Blow = {
	Killer: Player,
	At: number,
	Weapon: string?,
	Head: boolean,
	Distance: number?,
}

export type Notice = {
	Name: string,
	Kind: Kind,
	Weapon: string?,
	Head: boolean?,
	Distance: number?,
}

export type Config = {
	Credit: number,
	Killing: number,
	Named: { [string]: boolean },
	MobAttribute: string,
}

return {}
