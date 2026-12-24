local Config = require("./Config")
local Types = require("./Types")

local Ear = {}

function Ear.On(input: AudioDeviceInput): Types.Ear
	local analyzer = Instance.new("AudioAnalyzer")
	analyzer.Name = "VoiceLoudness"
	analyzer.SpectrumEnabled = false

	local wire = Instance.new("Wire")
	wire.SourceInstance = input
	wire.TargetInstance = analyzer
	wire.Parent = analyzer

	analyzer.Parent = input

	return { Input = input, Analyzer = analyzer, Wire = wire }
end

function Ear.Off(ear: Types.Ear)
	ear.Analyzer:Destroy()
end

function Ear.Loudness(ear: Types.Ear): number
	if not ear.Input.Active or ear.Input.Muted then return 0 end

	return Ear.FromLevel(ear.Analyzer.RmsLevel)
end

function Ear.FromLevel(level: number): number
	if level <= 0 then return 0 end

	local decibels = 20 * math.log10(level)

	return math.clamp((decibels - Config.Quiet) / (Config.Loud - Config.Quiet), 0, 1)
end

return Ear
