--[[@
	**GlassService**: breakable glass in the arenas' maps (Jae: the City's panes shatter into pieces)
	- **Which** (`Find`): when a map is built, every part wearing a glass MaterialVariant that's flat enough is tagged `BreakableGlass` (`GlobalFunctions.World.Glass`); glass baked into a building's mesh can't break on its own
	- **Shots** (`Shots`): projectiles fly through glass on every machine; when one is fired, its path is checked for panes and each breaks at the moment the shot reaches it, unless the shot hit someone first
	- **Bodies** (`Bodies`): a body hitting a pane at `Body.Speed` or faster (a ragdoll launch, not a sprint) breaks it
	- **Breaking** (`Break`): the pane is hidden and stops colliding; a long box pane only loses `Section` studs round the hit, its leftovers standing as new panes that can break in turn. `Shattered` sends every client the broken region, the hit, its velocity, a seed and the glass's look, and each client throws its own shards (`GlassHandler`). `Broke` fires on the server
	- **A reused map** (a new match on it) has its glass put back
]]
local Jloader = require("@game/ReplicatedStorage/JLoader")

local Bodies = require("@self/Bodies")
local Break = require("@self/Break")
local Config = require("@self/Config")
local Find = require("@self/Find")
local Shots = require("@self/Shots")

local GlassService = Jloader.CreateService({
	Name = script.Name,
	Signals = {
		Remote = { "Shattered" },
		Basic = { "Broke" },
	},
})

local started = false

local function rootOf(map: string): Instance?
	local found: Instance? = workspace

	for _, segment in Config.Map do
		found = found and found:FindFirstChild(segment)
	end

	return found and found:FindFirstChild(map)
end

function GlassService:Break(part: BasePart, point: Vector3, velocity: Vector3): boolean
	return Break.Pane(self, part, point, velocity)
end

function GlassService:Shot(shot)
	Shots.Follow(self, shot)
end

function GlassService:Reset()
	Break.Reset()
end

function GlassService:Load()
	if started then return end
	started = true

	local MapService = Jloader.GetService("MapService")

	Bodies.Follow(self)

	MapService.Built:Connect(function(map: string)
		local root = rootOf(map)

		Break.Reset()

		if root then
			Find.Tag(root)
		end
	end)

	MapService.Reused:Connect(function()
		Break.Reset()
	end)

	local current = MapService:Current()
	local root = current and rootOf(current)

	if root then
		Find.Tag(root)
	end
end

return GlassService
