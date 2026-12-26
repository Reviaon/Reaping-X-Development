--[[@
	**Rush**: the clothes tearing at the air under a player in free fall, on every client
	- **Told by speed** (`Config.Rush`), as a landing is: no jump on level ground reaches it, and it grows until the fall is one that kills
	- **One take a fall,** started unheard a little early, as a sound takes a moment to begin
	- **Over** the moment the body stops falling, whatever stopped it: the ground, a ledge caught, water, a scene. Its landing is heard on its own
]]
local Players = game:GetService("Players")

local Jloader = require("@game/ReplicatedStorage/JLoader")

local Config = require("./Config")
local Types = require("./Types")

local Rush = {}

local falling: { [Player]: Types.Faller } = {}

local function share(range: NumberRange, value: number): number
	return math.clamp((value - range.Min) / (range.Max - range.Min), 0, 1)
end

local function quiet(faller: Types.Faller)
	if not faller.Sound then return end

	Jloader.GlobalFunctions.SoundService:Stop(faller.Sound, Config.Rush.Fade)
	faller.Sound = nil
end

local function barred(character: Model): boolean
	for _, name in Config.Rush.Barred do
		if character:GetAttribute(name) then return true end
	end

	return false
end

--@ Another player's body is moved here in uneven steps, so its speed is read off its height and evened out
local function speedOf(faller: Types.Faller, own: boolean, delta: number): number
	local root = faller.Root
	local height = root.Position.Y
	local down = (faller.Height - height) / delta

	faller.Height = height

	if own and not root.Anchored then
		faller.Down = -root.AssemblyLinearVelocity.Y
	elseif math.abs(down) > Config.Rush.Moved then
		faller.Down = 0
	else
		faller.Down += (down - faller.Down) * math.min(delta / Config.Smooth, 1)
	end

	return faller.Down
end

local function follow(player: Player, delta: number)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local faller = falling[player]

	if not character or not root or not root:IsA("BasePart") then
		if faller then
			quiet(faller)
			falling[player] = nil
		end

		return
	end

	if not faller or faller.Root ~= root then
		if faller then
			quiet(faller)
		end

		falling[player] = { Root = root, Height = root.Position.Y, Down = 0, Volume = 0, Speed = 1 }
		return
	end

	local settings = Config.Rush
	local down = speedOf(faller, player == Players.LocalPlayer, delta)

	if down < settings.From or barred(character) then
		quiet(faller)
		return
	end

	if not faller.Sound then
		local sound = Jloader.GlobalFunctions.SoundService:TryPlay(settings.Sound, { Parent = root, Looped = true })
		if not sound then return end

		faller.Sound, faller.Volume, faller.Speed = sound, sound.Volume, sound.PlaybackSpeed
	end

	local sound = faller.Sound :: Sound
	local at = share(settings.Speed, down)

	sound.Volume = faller.Volume * settings.Gain * at
	sound.PlaybackSpeed = faller.Speed * (settings.Rate.Min + (settings.Rate.Max - settings.Rate.Min) * at)
end

function Rush.Step(delta: number)
	for _, player in Players:GetPlayers() do
		follow(player, delta)
	end
end

function Rush.Forget(player: Player)
	local faller = falling[player]
	if not faller then return end

	quiet(faller)
	falling[player] = nil
end

return Rush
