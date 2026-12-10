local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Jloader = require(ReplicatedStorage:WaitForChild("JLoader"))

local Config = require("../Config")

local Ambience = {}

local current: { [string]: string? } = {}
local playing: { [string]: Sound } = {}

function Ambience.Set(channel: string, path: string?, fadeIn: number?, fadeOut: number?)
	if path == current[channel] then return end

	local Sounds = Jloader.GlobalFunctions.SoundService

	if playing[channel] then
		Sounds:Stop(playing[channel], fadeOut or Config.SoundFade)
	end

	current[channel] = path
	playing[channel] = if path then Sounds:Play(path, { Looped = true, FadeIn = fadeIn or Config.SoundFade }) else nil
end

function Ambience.Duck(share: number)
	Jloader.GlobalFunctions.SoundService:TuneGroup(Config.DuckGroup, share, Config.SoundFade)
end

return Ambience
