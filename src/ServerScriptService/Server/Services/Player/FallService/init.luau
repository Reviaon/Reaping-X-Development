--[[@
	**FallService**: takes health for a fall, by the one rule in `FallLibrary`
	- **Seen here, not reported** (`Watch`): a body in `World.Live` that was coming down fast and was stopped at once, with something solid under it
	- **Rolled out of:** a player's landing roll (`CombatService.Rolled`), reported up to `Config.Early` before that or `Config.Settle` after, takes `FallLibrary.Rolled` studs off
	- **Too far to land** (`Limp`): the body is let go just short of the ground and hits it as a ragdoll. No roll helps it
	- **Never hurt by one:** a body coming down in water deep enough to swim in, a mob, a morph, and whoever a scene is moving (`Config.Held`)
	- **`Landed(character, fallen, harm)`** fires for every fall past `FallLibrary.Safe`: the studs it was worth, and the share of full health it took (0 when the roll took it all)
	- **Each client's own part** follows the same rule: `LandComponent` staggers, `RollHandler` rolls, `FallHandler` thuds
]]
local Players = game:GetService("Players")

local Jloader = require("@game/ReplicatedStorage/JLoader")
local FallLibrary = require("@game/ReplicatedStorage/Libraries/CharacterLibrary/FallLibrary")

local Config = require("@self/Config")
local Limp = require("@self/Limp")
local Watch = require("@self/Watch")

local FallService = Jloader.CreateService({ Name = script.Name })

FallService.Landed = Jloader.GlobalFunctions.Signal.new()

local rolls: { [Model]: number } = setmetatable({}, { __mode = "k" }) :: any
local started = false

local function alive(character: Model): boolean
	return Jloader.GlobalFunctions.StatusService:IsAlive(character)
end

local function spared(character: Model, floor: Vector3): boolean
	local GlobalFunctions = Jloader.GlobalFunctions

	return character:GetAttribute(Config.MobAttribute) ~= nil
		or GlobalFunctions.CharacterService.MorphOf(character) ~= nil
		or GlobalFunctions.StatusService:CheckStatuses(character, Config.Held)
		or GlobalFunctions.Water.Submerged(floor + Vector3.yAxis * Config.Deep)
end

local function hurt(character: Model, fallen: number, rolled: boolean)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 or not character.Parent then return end

	local harm = FallLibrary.Harm(fallen, rolled)

	FallService.Landed:Fire(character, fallen, harm)

	if harm > 0 then
		humanoid:TakeDamage(harm * humanoid.MaxHealth)
	end
end

local function falling(character: Model, root: BasePart, down: number, top: number)
	if Jloader.GlobalFunctions.RagdollService.IsRagdolled(character) or not alive(character) then return end

	local floor, left = Limp.Due(character, root, down, top)

	if floor and not spared(character, floor) then
		Limp.Drop(character, left)
	end
end

local function landed(character: Model, fallen: number, floor: Vector3)
	if not alive(character) or spared(character, floor) then return end

	if fallen >= FallLibrary.Limp then
		Limp.Lie(character, fallen)
		hurt(character, fallen, false)
		return
	end

	if not Players:GetPlayerFromCharacter(character) then
		hurt(character, fallen, false)
		return
	end

	local at = os.clock()

	task.delay(Config.Settle, function()
		local rolled = rolls[character]

		hurt(character, fallen, rolled ~= nil and rolled >= at - Config.Early)
	end)
end

function FallService:Load()
	if started then return end
	started = true

	Jloader.GetService("CombatService").Rolled:Connect(function(character: Model)
		rolls[character] = os.clock()
	end)

	task.spawn(Watch.Run, falling, landed)
end

return FallService
