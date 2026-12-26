local SoundService = game:GetService("SoundService")

local Config = require("./Config")
local Groups = require("./Groups")
local Registry = require("./Registry")
local Resident = require("./Resident")
local SoundTypes = require("../SoundTypes")

local Emitter = {}

local function speed(Entry: SoundTypes.Entry, Options: SoundTypes.PlayOptions, Authored: number?): number
	local Base = (Options.PlaybackSpeed or Authored or Entry.PlaybackSpeed or Config.Defaults.PlaybackSpeed) * (Options.Rate or 1)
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

	local Template = Entry.Templates and Entry.Templates[Id]
	local Sound: Sound

	if Template then
		Sound = Template:Clone()
		Sound.Name = Path
		Sound.Volume = Options.Volume or Template.Volume * (Options.Gain or 1)
		Sound.PlaybackSpeed = speed(Entry, Options, Template.PlaybackSpeed)
		Sound.Looped = if Options.Looped ~= nil then Options.Looped else Template.Looped
		Sound.TimePosition = Options.StartAt or (Trim and Trim[Id]) or Entry.StartAt or 0
		Sound.SoundGroup = Template.SoundGroup or Groups.Get(Registry.Category(Path))
	else
		Sound = Instance.new("Sound")
		Sound.Name = Path
		Sound.SoundId = Registry.ContentId(Id)
		Sound.Volume = Options.Volume or (Entry.Volume or Defaults.Volume) * (Options.Gain or 1)
		Sound.PlaybackSpeed = speed(Entry, Options)
		Sound.Looped = Looped
		Sound.TimePosition = Options.StartAt or (Trim and Trim[Id]) or Entry.StartAt or 0
		Sound.RollOffMinDistance = Entry.RollOffMinDistance or Defaults.RollOffMinDistance
		Sound.RollOffMaxDistance = Entry.RollOffMaxDistance or Defaults.RollOffMaxDistance
		Sound.SoundGroup = Groups.Get(Registry.Category(Path))
	end

	local Region = Entry.Region
	if Region then
		Sound.PlaybackRegionsEnabled = true
		Sound.LoopRegion = Region
	end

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
