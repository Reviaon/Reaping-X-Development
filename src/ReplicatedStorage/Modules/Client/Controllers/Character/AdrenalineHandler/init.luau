local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Jloader = require("@game/ReplicatedStorage/JLoader")
local AdrenalineHandler = Jloader.CreateHandler({ Name = script.Name })

local Config = require("@self/Config")
local Danger = require("@self/Danger")
local Types = require("@self/Types")

local beat: Types.Beat = { Sound = nil, Volume = 0, Speed = 1, Level = 0, Elapsed = 0 }
local started = false

local function sounds()
	return Jloader.GlobalFunctions.SoundService
end

local function stop()
	if beat.Sound then
		sounds():Stop(beat.Sound, Config.StopFade)
	end

	beat.Sound = nil
end

local function start()
	local sound = sounds():TryPlay(Config.Sound, { Looped = true })
	if not sound then return end

	beat.Sound = sound
	beat.Volume = sound.Volume
	beat.Speed = sound.PlaybackSpeed
	sound.Volume = 0
end

local function goal(): number?
	local character = Players.LocalPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not character or not humanoid or not root or not root:IsA("BasePart") or humanoid.Health <= 0 then return nil end

	local id = character:GetAttribute(Config.IdAttribute)
	return Danger.Level(root, humanoid, if typeof(id) == "string" then id else nil)
end

local function step(dt: number)
	beat.Elapsed += dt
	if beat.Elapsed < Config.Interval then return end

	local elapsed = beat.Elapsed
	beat.Elapsed = 0

	local target = goal()

	if not target then
		beat.Level = 0
		stop()
		return
	end

	local rate = if target > beat.Level then Config.Rise else Config.Fall
	beat.Level += (target - beat.Level) * (1 - math.exp(-rate * elapsed))

	if not beat.Sound then
		if beat.Level >= Config.On then
			start()
		end

		if not beat.Sound then return end
	end

	if beat.Level < Config.Off then
		stop()
		return
	end

	local level = math.clamp((beat.Level - Config.Off) / (1 - Config.Off), 0, 1)

	sounds():Tune(beat.Sound, {
		Volume = beat.Volume * math.lerp(Config.Gain.Quiet, Config.Gain.Loud, level),
		PlaybackSpeed = beat.Speed * math.lerp(Config.Speed.Calm, Config.Speed.Racing, level),
	}, Config.Interval)
end

function AdrenalineHandler.Level(): number
	return beat.Level
end

function AdrenalineHandler:Load()
	if started then return end
	started = true

	RunService.Heartbeat:Connect(step)

	Players.LocalPlayer.CharacterAdded:Connect(function()
		beat.Level = 0
		stop()
	end)
end

return AdrenalineHandler
