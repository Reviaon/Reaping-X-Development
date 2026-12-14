--[[@
	**StealthLibrary**: the character attributes stealth is told through, shared by the server and every client
	- **Sneaking:** set by `StealthService` while the player crouches (their client reports it); mobs read it
	- **Stealthed:** set by `StealthService` while a sneaking player is in grass; their own client fades them, every other client hides them
]]
return {
	Sneaking = "Sneaking", --@ Server-owned character attribute: true while the player crouches
	Stealthed = "Stealthed", --@ Server-owned character attribute: true while a sneaking player is among grass
}
