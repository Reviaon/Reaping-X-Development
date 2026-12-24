--[[@
	**FireService**: everything that burns, and what puts it out
	- **Lighting** (`Held`): a player's client asks (`LightHeld`: the prompt at a fire, or an arrow's tip held in it); the server lights what they hold if they stand by a fire (`World/Fire`)
	  - **An arrow** on the string of a `flammable` weapon stays lit until it is loosed (`Loosed`, from `RangedService`); **a weapon with a `flame`** (the torch) burns for `flame.seconds`, and its wick is then a fire like any other
	  - Both go out put away, in water, in the rain and under a carrier. Holding something lit by a cold fire, the same request lights that fire instead
	  - **A lit torch** sets alight whoever it hits, and grass it is swung through
	- **Burning** (`Ignite`): the part that was hit burns, not the whole body; the `IsBurning` status hurts them every `Config.Burn.Interval`, more for each part burning
	  - **It spreads** once from each part to the one next to it (`Config.Spread`), and both go out together
	  - **It takes hold** at `Config.Grip.Parts` parts: from there it no longer dies down, and takes another part every `Every` seconds
	  - **Engulfed** (`Engulf`), with every part burning: they fall and burn to death, unless they fall into water
	  - **Out** by water (a part at a time, or all of them waist deep), by dives and landing rolls (`CombatService.Dived` and `Rolled`, `Config.Burn.Roll` parts each), quicker in rain, or by burning down
	  - A death by fire goes to whoever set it (`KillService:Credit`)
	- **Body to body** (`Pass`): somebody burning lights whoever they are pressed against, and anybody they push, grab or tackle; pushing somebody who burns lights the arm that did it. Stopping in grass lights that too
	- **Standing in a fire** (`Contact`) catches from the ground up, one part at a time. Running through doesn't
	- **Brush** (`Brush`, `Shots`): a burning arrow lights the first grass or bush it flies through, and the one it lands in; that spreads plant to plant, further downwind, and each is burnt for the rest of the match
	- **Fields** (`Field`): ground on fire with no fire of its own in it (a wildfire's front), as a test of a point. Standing in one is standing in a fire; `Char` burns a plant down with it
	- **Hearths**: a fire with fuel burns down; rain and a carrier's wash put any out. One with fuel left can be lit again, and the map's own take again by themselves once it is calm
	- Anything on the server can call `Ignite` and `Scorch`; what it all looks like is each client's `FireHandler`
]]
local Players = game:GetService("Players")

local Jloader = require("@game/ReplicatedStorage/JLoader")
local Fire = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Fire")

local Brush = require("@self/Brush")
local Burns = require("@self/Burns")
local Config = require("@self/Config")
local Contact = require("@self/Contact")
local Hearths = require("@self/Hearths")
local Held = require("@self/Held")
local Pass = require("@self/Pass")
local Shots = require("@self/Shots")

local FireService = Jloader.CreateService({
	Name = script.Name,
	Signals = {
		Remote = { "LightHeld" },
	},
})

local asked: { [Player]: number } = {}
local started = false

function FireService:Ignite(victim: Model, at: (string | Vector3)?, seconds: number?, by: Model?): boolean
	return Burns.Start(victim, at, seconds, by)
end

function FireService:Douse(victim: Model)
	Burns.Stop(victim)
end

function FireService:Light(character: Model, anywhere: boolean?): boolean
	return Held.Light(character, anywhere)
end

function FireService:Loosed(character: Model): boolean
	return Held.Out(character)
end

function FireService:Shot(shot)
	Shots.Follow(shot)
end

function FireService:Scorch(point: Vector3, by: Model?): boolean
	return Brush.At(point, by)
end

function FireService:Char(part: BasePart, seconds: number): boolean
	return Brush.Char(part, seconds)
end

function FireService:Field(field: (point: Vector3) -> boolean)
	Contact.Field(field)
end

function FireService:Touched(from: Model, to: Model)
	Pass.Between(from, to)
end

local function use(character: Model)
	if not Held.Is(character) then
		Held.Light(character)
		return
	end

	local root = character:FindFirstChild("HumanoidRootPart")
	local source = if root and root:IsA("BasePart") then Fire.Closest(Fire.Cold(), root.Position, Fire.Config.Reach + Config.Slack) else nil

	if source then
		Hearths.Relight(source)
	end
end

local function weather(delta: number, now: number)
	Hearths.Weather(delta, now)
	Brush.Weather(delta)
	Burns.Weather(delta, now)
	Held.Weather(delta)
end

local function run()
	local weathered = os.clock()

	while true do
		local now = os.clock()

		Hearths.Step()
		Brush.Step(now)
		Contact.Step(now)
		Pass.Step(now)
		Burns.Step(now)
		Held.Step(now)

		if now - weathered >= Config.Weather.Every then
			weather(now - weathered, now)
			weathered = now
		end

		task.wait(Config.Poll)
	end
end

function FireService:Load()
	if started then return end
	started = true

	self.LightHeld:Connect(function(player: Player)
		local now = os.clock()
		local character = player.Character
		if not character or now - (asked[player] or 0) < Config.Cooldown then return end

		asked[player] = now
		use(character)
	end)

	local CombatService = Jloader.GetService("CombatService")
	local MapService = Jloader.GetService("MapService")

	CombatService.Dived:Connect(Burns.Beat)
	CombatService.Rolled:Connect(Burns.Beat)
	CombatService.Swung:Connect(Held.Swung)

	CombatService.Provoked:Connect(function(attacker, victim, _damage, contact, strike)
		Held.Struck(attacker, victim, contact, strike)
	end)

	Jloader.GlobalFunctions.PairSceneService.Started:Connect(function(scene)
		Pass.Between(scene.Attacker, scene.Victim)
	end)

	MapService.Built:Connect(Brush.Restore)
	MapService.Reused:Connect(Brush.Restore)

	Players.PlayerRemoving:Connect(function(player: Player)
		asked[player] = nil
	end)

	task.spawn(run)
end

return FireService
