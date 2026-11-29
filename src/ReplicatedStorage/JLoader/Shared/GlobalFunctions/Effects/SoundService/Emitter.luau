local SoundService = game:GetService("SoundService")

local Config = require("./Config")
local Groups = require("./Groups")
local Registry = require("./Registry")
local Resident = require("./Resident")
local SoundTypes = require("../SoundTypes")

local Emitter = {}

local function speed(Entry: SoundTypes.Entry, Options: SoundTypes.PlayOptions): number
	local Base = Options.PlaybackSpeed or Entry.PlaybackSpeed or Config.Defaults.PlaybackSpeed
	local Pitch = Entry.Pitch
	if not Pitch or Pitch <= 0 then
		return Base
	end

	return Base * (1 + Registry.Rng:NextNumber(-Pitch, Pitch))
end

function Emitter.Create(Path: string, Entry: SoundTypes.Entry, Id: number, Options: SoundTypes.PlayOptions): (Sound, Instance?)
	local Defaults = Config.Defaults
	local Trim = Entry.Trim

	Resident.Hold(Id, Path)

	local Looped = Options.Looped
	if Looped == nil then
		Looped = Entry.Looped == true
	end

	local Sound = Instance.new("Sound")
	Sound.Name = Path
	Sound.SoundId = Registry.ContentId(Id)
	Sound.Volume = Options.Volume or Entry.Volume or Defaults.Volume
	Sound.PlaybackSpeed = speed(Entry, Options)
	Sound.Looped = Looped
	Sound.TimePosition = Options.StartAt or (Trim and Trim[Id]) or Entry.StartAt or 0
	Sound.RollOffMinDistance = Defaults.RollOffMinDistance
	Sound.RollOffMaxDistance = Entry.RollOffMaxDistance or Defaults.RollOffMaxDistance
	Sound.SoundGroup = Groups.Get(Registry.Category(Path))

	local Position = Options.Position
	if Position then
		local Holder = Instance.new("Attachment")
		Holder.Name = Path
		Holder.WorldPosition = Position
		Holder.Parent = workspace.Terrain
		Sound.Parent = Holder
		return Sound, Holder
	end

	Sound.Parent = Options.Parent or SoundService
	return Sound, nil
end

return Emitter
