local RunService = game:GetService("RunService")

local Jloader = require("@game/ReplicatedStorage/JLoader")
local CannonHandler = Jloader.CreateHandler({ Name = script.Name })

local Config = require("@self/Config")
local Types = require("@self/Types")

local current: Types.Announcement? = nil
local waiting = 0
local started = false

local function sounds()
	return Jloader.GlobalFunctions.SoundService
end

local function play()
	waiting -= 1

	local sound = sounds():TryPlay(Config.Sound)
	if not sound then
		waiting = 0
		return
	end

	current = {
		Sound = sound,
		Started = os.clock(),
		Peak = 0,
		Armed = false,
		Quiet = 0,
		Passed = false,
		Fading = false,
	}
end

local function listen(announcement: Types.Announcement, dt: number)
	local sound = announcement.Sound
	local loudness = sound.PlaybackLoudness

	announcement.Armed = announcement.Armed or loudness >= Config.Blast
	announcement.Peak = math.max(announcement.Peak, loudness)
	announcement.Quiet = if announcement.Armed and loudness < announcement.Peak * Config.Tail then announcement.Quiet + dt else 0

	announcement.Passed = announcement.Quiet >= Config.Settle
		or sound.TimePosition >= Config.Latest
		or os.clock() - announcement.Started >= Config.Stuck
end

local function fade(announcement: Types.Announcement)
	announcement.Fading = true
	sounds():Stop(announcement.Sound, Config.Fade)

	task.delay(Config.Fade, function()
		if current == announcement then
			current = nil
		end
	end)
end

local function step(dt: number)
	local announcement = current

	if announcement and not announcement.Fading and (not announcement.Sound.Parent or not announcement.Sound.Playing) then
		current = nil
		announcement = nil
	end

	if not announcement then
		if waiting > 0 then
			play()
		end

		return
	end

	if announcement.Fading then return end

	if not announcement.Passed then
		listen(announcement, dt)
	end

	if announcement.Passed and waiting > 0 then
		fade(announcement)
	end
end

function CannonHandler.Waiting(): number
	return waiting + (if current and not current.Fading then 1 else 0)
end

function CannonHandler:Load()
	if started then return end
	started = true

	task.spawn(sounds().Preload, sounds(), Config.Sound)

	Jloader.GetService("TributeService").Cannon:Connect(function()
		waiting += 1
	end)

	RunService.Heartbeat:Connect(step)
end

return CannonHandler
