local EnvironmentLibrary = require("@game/ReplicatedStorage/Libraries/EnvironmentLibrary/Types")

export type Feature = EnvironmentLibrary.Feature

export type Context = {
	Arena: string,
	Name: string,
	Feature: Feature,
	Root: Instance,
	Target: Instance,
}

export type Kind = {
	Run: (context: Context) -> (),
}

export type Config = {
	Map: { string },
	Start: string,
	Delay: number,
}

return {}
