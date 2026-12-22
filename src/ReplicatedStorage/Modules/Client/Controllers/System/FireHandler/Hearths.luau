local Fire = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Fire")
local SoundService = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Effects/SoundService")

local Config = require("./Config")
local Types = require("./Types")

local Hearths = {}

local heard: { [Instance]: Types.Hearth } = {}

local function nearest(): { Instance }
	local eye = workspace.CurrentCamera.CFrame.Position
	local far: { [Instance]: number } = {}
	local found = {}

	for _, source in Fire.Sources() do
		local distance = (Fire.Middle(source) - eye).Magnitude

		if distance <= Config.Hearths.Range then
			far[source] = distance
			table.insert(found, source)
		end
	end

	table.sort(found, function(a, b)
		return far[a] < far[b]
	end)

	return { table.unpack(found, 1, math.min(#found, Config.Hearths.Most)) }
end

local function look()
	local chosen = nearest()

	for source, hearth in heard do
		if table.find(chosen, source) then continue end

		heard[source] = nil

		if hearth.Sound then
			SoundService:Stop(hearth.Sound, Config.Sounds.Fade)
		end
	end

	for _, source in chosen do
		if heard[source] then continue end

		heard[source] = {
			Sound = SoundService:TryPlay(Config.Sounds.Hearth, { Parent = source, FadeIn = Config.Sounds.Fade, StartAt = math.random() * 30 }),
		}
	end
end

function Hearths.Run()
	while true do
		look()
		task.wait(Config.Hearths.Poll)
	end
end

return Hearths
