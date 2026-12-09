local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Jloader = require(ReplicatedStorage:WaitForChild("JLoader"))

local Config = require("./Config")

local Ambience = {}

local current: string? = nil
local playing: Sound? = nil

function Ambience.Set(path: string?)
	if path == current then return end

	local Sounds = Jloader.GlobalFunctions.SoundService

	if playing then
		Sounds:Stop(playing, Config.SoundFade)
	end

	current = path
	playing = if path then Sounds:Play(path, { Looped = true, FadeIn = Config.SoundFade }) else nil
end

return Ambience
