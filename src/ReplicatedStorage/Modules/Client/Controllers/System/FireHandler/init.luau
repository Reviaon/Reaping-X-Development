--[[@
	**FireHandler**: fire on this client: people, brush, torches and hearths
	- **Bodies:** each part the server says burns (`Fire.Parts`) has its own pooled flame, cut to that part, and one light serves the whole body; nothing is copied onto the character
	  - **The flame is the timer:** it grows as the part catches and sinks as its time runs out
	  - Put out, it smokes a moment; somebody it kills keeps burning a while
	- **Drawn:** fires the server marks with a kind (burning brush, a lit torch) get a pooled flame from the `FireLibrary` look of that name, nearest first
	- **Char:** a plant that burns blackens and falls to stubble or a husk as it does, and stays that way
	- **Low:** a hearth sinks over its last seconds; put out, it goes in a puff and smokes on
	- **Signals:** a placed campfire sends up a column of smoke everybody can see over the trees; by night the fire lights it from below. Put out, the last of it drifts away
	- **Hearths:** the nearest few fires crackle
	- **Prompt:** beside a fire with an unlit arrow or torch in hand, one prompt offers to light it; beside a cold hearth holding something lit, it offers to light the hearth
	- **`Light`** asks the server to; the bow asks too, once its arrow's tip has been held in a fire (`Arrow/Ember`)
]]
local Jloader = require("@game/ReplicatedStorage/JLoader")

local Bodies = require("@self/Bodies")
local Char = require("@self/Char")
local Drawn = require("@self/Drawn")
local Hearths = require("@self/Hearths")
local Low = require("@self/Low")
local Prompt = require("@self/Prompt")
local Signals = require("@self/Signals")

local FireHandler = Jloader.CreateHandler({ Name = script.Name })

local started = false

function FireHandler:Light()
	local service = Jloader.GetService("FireService")

	if service and service.LightHeld then
		service.LightHeld:Fire()
	end
end

function FireHandler:Load()
	if started then return end
	started = true

	task.spawn(Bodies.Run)
	task.spawn(Char.Run)
	task.spawn(Drawn.Run)
	task.spawn(Hearths.Run)
	task.spawn(Low.Run)
	task.spawn(Signals.Run)

	task.spawn(Prompt.Run, function()
		self:Light()
	end)
end

return FireHandler
