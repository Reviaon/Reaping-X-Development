local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

local Config = require("./Config")
local Registry = require("./Registry")

local Resident = {
	Held = {} :: { [number]: Sound },
	Folder = nil :: Folder?,
}

local function folder(): Folder
	local Existing = Resident.Folder
	if Existing and Existing.Parent then
		return Existing
	end

	local Made = Instance.new("Folder")
	Made.Name = Config.Resident
	Made.Parent = SoundService

	Resident.Folder = Made
	return Made
end

function Resident.Hold(Id: number, Path: string): Sound?
	if not (RunService:IsClient() and RunService:IsRunning()) then
		return nil
	end

	local Existing = Resident.Held[Id]
	if Existing and Existing.Parent then
		return Existing
	end

	local Sound = Instance.new("Sound")
	Sound.Name = Path
	Sound.SoundId = Registry.ContentId(Id)
	Sound.Volume = 0
	Sound.Parent = folder()

	Resident.Held[Id] = Sound
	return Sound
end

return Resident
