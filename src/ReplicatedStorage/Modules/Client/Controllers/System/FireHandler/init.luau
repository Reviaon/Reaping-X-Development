--[[@
	**FireHandler**: people on fire, and lighting an arrow, on this client
	- **Bodies:** each part the server says burns (`Fire.Parts`) has its own pooled flame, cut to that part, and one light serves the whole body; nothing is copied onto the character
	  - **The flame is the timer:** it grows as the part catches and sinks as its time runs out, so a dive that beats some off shows
	  - Put out, it smokes a moment; somebody it kills keeps burning a while
	- **Hearths:** the nearest few fires crackle
	- **Prompt:** beside a fire with an unlit arrow on the string, one prompt offers to light it; it moves from fire to fire
	- **`Light`** asks the server to; the bow asks too, once its arrow's tip has been held in a fire (`Arrow/Ember`)
]]
local Jloader = require("@game/ReplicatedStorage/JLoader")
local CombatConfig = require("@game/ReplicatedStorage/Modules/Client/Controllers/Character/CombatHandler/Config")

local Bodies = require("@self/Bodies")
local Hearths = require("@self/Hearths")
local Prompt = require("@self/Prompt")

local FireHandler = Jloader.CreateHandler({ Name = script.Name })

local started = false

local function flammable(weapon: string): boolean
	local projectile = CombatConfig:ResolveRanged(weapon)
	return projectile ~= nil and projectile.flammable == true
end

function FireHandler:Light()
	local service = Jloader.GetService("FireService")

	if service and service.LightArrow then
		service.LightArrow:Fire()
	end
end

function FireHandler:Load()
	if started then return end
	started = true

	task.spawn(Bodies.Run)
	task.spawn(Hearths.Run)

	task.spawn(Prompt.Run, function()
		self:Light()
	end, flammable)
end

return FireHandler
