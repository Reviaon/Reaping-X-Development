--[[@
	**NoiseService**: what can be heard in the arena, for anything that listens
	- **A noise** has a kind, a place, a loudness from 0 to 1 and whoever made it, if anyone; one source keeps one noise of each kind, renewed while it goes on
	- **Kinds** are modules in `Kinds`, found by name; a new one is a module and a `NoiseService:Make` call where it happens
	- **Sources** are modules in `Sources`, run once at the start: each listens to one part of the game (feet, fights, shots, glass) and calls `Make`, so those systems know nothing about noise
	- **Racket** (`Racket`): the more noise a player keeps making, the further each further noise of theirs carries. Voice is left out of it
	- **Listeners ask** with `NoiseService:All`; how far each one hears is theirs to say (a mob's `hearing`, `MobService/Senses/Hearing`)
	- **Voice** comes from the speaker's own client as one number; the server checks it, limits its rate and places it at that player's character
]]
local Players = game:GetService("Players")

local Jloader = require("@game/ReplicatedStorage/JLoader")

local Config = require("@self/Config")
local Racket = require("@self/Racket")
local Types = require("@self/Types")

local NoiseService = Jloader.CreateService({
	Name = script.Name,
	Signals = { Remote = { "Voice" } },
})

local VOICE = "Voice"

local kinds: { [string]: Types.Kind } = {}
local noises: { Types.Noise } = {}
local reported: { [Player]: number } = {}
local started = false

local function kindOf(name: string): Types.Kind
	local kind = kinds[name]
	if kind then return kind end

	local module = script.Kinds:FindFirstChild(name)

	if not module or not module:IsA("ModuleScript") then
		error(`[NoiseService] There is no noise kind named "{name}" under {script.Kinds:GetFullName()}.`, 2)
	end

	kind = require(module) :: any
	kinds[name] = kind

	return kind
end

local function prune(now: number)
	for index = #noises, 1, -1 do
		local noise = noises[index]

		if now - noise.At > kindOf(noise.Kind).Kept or (noise.Source and not noise.Source.Parent) then
			table.remove(noises, index)
		end
	end
end

local function carried(settings: Types.Kind, source: Model?, loudness: number): number
	if not settings.Adds or not source then return loudness end

	return loudness * math.lerp(settings.Alone or 1, 1, Racket.Add(source, settings.Adds * loudness))
end

local function same(noise: Types.Noise, kind: string, source: Model?, position: Vector3): boolean
	if noise.Kind ~= kind or noise.Source ~= source then return false end

	return source ~= nil or (noise.Position - position).Magnitude <= Config.Merge
end

local function rootOf(character: Model?): BasePart?
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")

	return if humanoid and humanoid.Health > 0 and root and root:IsA("BasePart") then root else nil
end

function NoiseService:Kinds(): { string }
	local names = {}

	for _, module in script.Kinds:GetChildren() do
		table.insert(names, module.Name)
	end

	table.sort(names)

	return names
end

function NoiseService:Make(kind: string, source: Model?, position: Vector3, loudness: number)
	local now = os.clock()
	local heard = carried(kindOf(kind), source, math.clamp(loudness, 0, 1))

	prune(now)

	for _, noise in noises do
		if same(noise, kind, source, position) then
			noise.Position, noise.Loudness, noise.At = position, heard, now
			return
		end
	end

	table.insert(noises, { Kind = kind, Source = source, Position = position, Loudness = heard, At = now })
end

function NoiseService:All(): { Types.Noise }
	if #noises > 0 then
		prune(os.clock())
	end

	return noises
end

function NoiseService:Racket(source: Model): number
	return Racket.Of(source)
end

function NoiseService:HandleVoice(player: Player, loudness: unknown)
	if typeof(loudness) ~= "number" or loudness ~= loudness then return end

	local now = os.clock()
	local last = reported[player]
	if last and now - last < (kindOf(VOICE).Every or 0) then return end

	local character = player.Character
	local root = rootOf(character)
	if not root then return end

	reported[player] = now
	self:Make(VOICE, character, root.Position, loudness)
end

function NoiseService:Init()
	self.Voice:Connect(function(player, loudness)
		self:HandleVoice(player, loudness)
	end)

	Players.PlayerRemoving:Connect(function(player)
		reported[player] = nil
	end)
end

function NoiseService:Load()
	if started then return end
	started = true

	for _, module in script.Sources:GetChildren() do
		if module:IsA("ModuleScript") then
			(require(module) :: any)(self)
		end
	end
end

return NoiseService
