--[[@
	**VoiceHandler**: tells the server how loudly this player is talking on voice chat, so the arena can hear them (`NoiseService`)
	- **Why here:** only the speaker's own game can read their microphone; the server and everyone else read 0
	- **What is sent:** one loudness from 0 to 1 while they talk, and nothing while they are quiet, muted or without voice chat; never any sound
	- **Where it reads:** the `AudioDeviceInput` Roblox gives a player with voice chat, wired to an `AudioAnalyzer` with its spectrum off
]]
local Players = game:GetService("Players")

local Jloader = require("@game/ReplicatedStorage/JLoader")
local VoiceHandler = Jloader.CreateHandler({ Name = script.Name })

local Config = require("@self/Config")
local Ear = require("@self/Ear")
local Types = require("@self/Types")

local ears: { [AudioDeviceInput]: Types.Ear } = {}
local listening = false

local function loudest(): number
	local level = 0

	for _, ear in ears do
		level = math.max(level, Ear.Loudness(ear))
	end

	return level
end

local function listen()
	local NoiseService = Jloader.GetService("NoiseService")
	local began: number? = nil
	local spoke, sent, peak = -math.huge, -math.huge, 0

	while next(ears) ~= nil do
		local now = os.clock()
		local level = loudest()

		if level > 0 then
			began = began or now
			spoke = now
			peak = math.max(peak, level)
		elseif now - spoke > Config.Hold then
			began, peak = nil, 0
		end

		if began and peak > 0 and now - began >= Config.Open and now - sent >= Config.Send then
			NoiseService.Voice:Fire(peak)
			sent, peak = now, 0
		end

		task.wait(Config.Sample)
	end

	listening = false
end

local function added(child: Instance)
	if not child:IsA("AudioDeviceInput") or ears[child] then return end

	ears[child] = Ear.On(child)

	if not listening then
		listening = true
		task.spawn(listen)
	end
end

local function removed(child: Instance)
	if not child:IsA("AudioDeviceInput") then return end

	local ear = ears[child]

	if ear then
		ears[child] = nil
		Ear.Off(ear)
	end
end

function VoiceHandler:Load()
	local player = Players.LocalPlayer

	player.ChildAdded:Connect(added)
	player.ChildRemoved:Connect(removed)

	for _, child in player:GetChildren() do
		added(child)
	end
end

return VoiceHandler
