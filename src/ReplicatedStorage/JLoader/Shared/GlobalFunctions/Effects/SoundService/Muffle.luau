local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Config = require("./Config")

local Muffle = {
	Keys = {} :: { [string]: boolean },
}

local added: RBXScriptConnection? = nil
local NAME = "Muffle"

local function muffled(): boolean
	return next(Muffle.Keys) ~= nil
end

local function effect(group: SoundGroup): EqualizerSoundEffect
	local existing = group:FindFirstChild(NAME)
	if existing and existing:IsA("EqualizerSoundEffect") then return existing end

	local made = Instance.new("EqualizerSoundEffect")
	made.Name = NAME
	made.LowGain = 0
	made.MidGain = 0
	made.HighGain = 0
	made.Enabled = false
	made.Parent = group

	return made
end

local function level(group: Instance, fade: number)
	if not group:IsA("SoundGroup") or Config.Muffle.Clear[group.Name] then return end

	local eq = effect(group)
	local on = muffled()
	local gains = Config.Muffle

	eq.Enabled = true

	local tween = TweenService:Create(eq, TweenInfo.new(fade), {
		LowGain = if on then gains.LowGain else 0,
		MidGain = if on then gains.MidGain else 0,
		HighGain = if on then gains.HighGain else 0,
	})

	if not on then
		tween.Completed:Once(function(state)
			if state == Enum.PlaybackState.Completed and not muffled() then
				eq.Enabled = false
			end
		end)
	end

	tween:Play()
end

function Muffle.Set(key: string, on: boolean, fade: number?)
	if (Muffle.Keys[key] == true) == on then return end

	if on then
		Muffle.Keys[key] = true
	else
		Muffle.Keys[key] = nil
	end

	for _, child in SoundService:GetChildren() do
		level(child, fade or 0)
	end

	if muffled() and not added then
		added = SoundService.ChildAdded:Connect(function(child)
			level(child, 0)
		end)
	elseif not muffled() and added then
		added:Disconnect()
		added = nil
	end
end

return Muffle
