local StealthLibrary = require("@game/ReplicatedStorage/Libraries/CharacterLibrary/StealthLibrary")

return {
	Attribute = StealthLibrary.Sneaking, --@ Server-owned character attribute mobs read; true while the player crouches
	Stealthed = StealthLibrary.Stealthed, --@ Server-owned character attribute: true while a sneaking player is among grass, so other players can't see them
	Betrayed = { "IsBurning", "ProjectileLit" }, --@ Character attributes that keep them in plain sight: fire on them or on their arrow
	Poll = 0.15, --@ Seconds between checks of who is hidden in grass
	Grass = { --@ What counts as being in grass: the feet inside a grass clump's footprint (`EnvironmentService` `WindGrass`; the Forest's clumps are 7-10 studs across, about 4.5 apart)
		Share = 0.6, --@ Share of a clump's half-width either way from its middle the feet must be within to go into hiding
		Keep = 0.8, --@ The same share to stay hidden once in, so the edge of a patch doesn't flicker
		Height = 3, --@ Studs above or below the clump's base the feet may be
	},
}
