--[[@
	**FireService**: arrows lit at fires, and whoever burns
	- **Lighting:** a player's client asks (`LightArrow`: the prompt at a fire, or the arrow's tip held in it); the server lights the arrow if they stand by a fire (`World/Fire`) with one on the string of a `flammable` weapon
	  - It stays lit until it is loosed (`Loosed`, from `RangedService`), burns out, is put away, or gets wet
	- **Burning** (`Ignite`): the part that was hit burns, not the whole body; the `IsBurning` status hurts them every `Config.Burn.Interval`, more for each part burning
	  - **It spreads** once from each part to the one next to it (`Config.Spread`), and both go out together. The same part set alight again starts over
	  - **Out** by water, by diving (`CombatService.Dived` beats some of it off each time), or by burning down
	  - A death while burning goes to whoever hit them last (`KillService`)
	- **Standing in a fire** (`Contact`): whatever is in the flames for `Config.Contact.Catch` seconds catches, on players, NPCs and mobs alike. Rolling through doesn't
	- Anything on the server can call `Ignite`; what it looks like is each client's `FireHandler`
]]
local Players = game:GetService("Players")

local Jloader = require("@game/ReplicatedStorage/JLoader")

local Arrows = require("@self/Arrows")
local Burns = require("@self/Burns")
local Config = require("@self/Config")
local Contact = require("@self/Contact")

local FireService = Jloader.CreateService({
	Name = script.Name,
	Signals = {
		Remote = { "LightArrow" },
	},
})

local asked: { [Player]: number } = {}
local started = false

function FireService:Ignite(victim: Model, at: (string | Vector3)?, seconds: number?): boolean
	return Burns.Start(victim, at, seconds)
end

function FireService:Douse(victim: Model)
	Burns.Stop(victim)
end

function FireService:Light(character: Model, anywhere: boolean?): boolean
	return Arrows.Light(character, anywhere)
end

function FireService:Loosed(character: Model): boolean
	return Arrows.Out(character)
end

local function run()
	while true do
		local now = os.clock()

		Contact.Step(now)
		Burns.Step(now)
		Arrows.Step(now)
		task.wait(Config.Poll)
	end
end

function FireService:Load()
	if started then return end
	started = true

	self.LightArrow:Connect(function(player: Player)
		local now = os.clock()
		local character = player.Character
		if not character or now - (asked[player] or 0) < Config.Cooldown then return end

		asked[player] = now
		Arrows.Light(character)
	end)

	Jloader.GetService("CombatService").Dived:Connect(Burns.Beat)

	Players.PlayerRemoving:Connect(function(player: Player)
		asked[player] = nil
	end)

	task.spawn(run)
end

return FireService
