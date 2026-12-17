--[[@
	**BorderService**: the arena's spherical shell of hexagon cells, which keeps everyone inside and can close in
	- **Only once an arena is established** (Jae): a match starting there calls `Establish(arena)` (`loadmatch` now; the round system later), and it's raised round the start platforms at the arena's `Border.Radius` (`EnvironmentLibrary/Arenas`) as soon as its map stands; an arena without one has none. A map merely built (the starting arena at play start) has no border. `Close()` takes it down; so does another arena being set
	- **Commands** (`border`, `bordertest`) raise it anywhere, established or not
	- **Shrink** moves it to a new radius (and centre) over some seconds. Nothing calls it yet: the round system will drive the closing, phase by phase
	- **The plan** is written to Workspace (`GlobalFunctions.World.Border`) as server times, so every client draws the same shell without anything ticking over the network
	- **Touching it** (`Contact`): a body whose root gets within `Contact.Reach` of the shell is hurt, thrown back toward the centre and ragdolled (`Contact.Launch`, a finisher; a body that can't ragdoll is stunned and knocked back instead), and every client sees a pulse where it touched. `Touched` fires with the character and the point
	- **Projectiles** stop at it on every client and pulse it there; a thrown weapon ricochets at the thrower's nearest threat (`RangedService/Ricochet`)
]]
local Jloader = require("@game/ReplicatedStorage/JLoader")
local Border = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Border")

local Arena = require("@self/Arena")
local Contact = require("@self/Contact")
local Plan = require("@self/Plan")

local BorderService = Jloader.CreateService({
	Name = script.Name,
	Signals = {
		Remote = { "Pulse" },
		Basic = { "Changed", "Touched" },
	},
})

local started = false

function BorderService:At(): (Vector3?, number?)
	return Border.At()
end

function BorderService:Gap(point: Vector3): number?
	return Border.Gap(point)
end

function BorderService:Raise(centre: Vector3, radius: number)
	local now = workspace:GetServerTimeNow()
	Plan.Write(centre, centre, radius, radius, now, now)
	self.Changed:Fire(centre, radius)
end

function BorderService:Shrink(radius: number, seconds: number, centre: Vector3?): boolean
	local from, current = Border.At()
	if not from or not current then return false end

	local now = workspace:GetServerTimeNow()
	Plan.Write(from, centre or from, current, math.max(radius, 0), now, now + math.max(seconds, 0))
	self.Changed:Fire(centre or from, radius)

	return true
end

function BorderService:Establish(arena: string)
	Arena.Establish(self, arena)
end

function BorderService:Close()
	Arena.Close(self)
end

function BorderService:Lower()
	Plan.Clear()
	self.Changed:Fire(nil, nil)
end

function BorderService:Init()
	if started then return end
	started = true

	Plan.Clear()
	Contact.Follow(self)
	Arena.Follow(self)
end

return BorderService
