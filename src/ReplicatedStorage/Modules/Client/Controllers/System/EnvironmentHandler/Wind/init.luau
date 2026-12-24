--[[@
	**Wind**: the wind made visible and heard, in every arena, with no setup per arena. Clients only
	- **Rides the gusts:** `GlobalFunctions.WindFronts` says where a gust is; each part below does more there and little in a lull
	- **Gusts** (`Gusts`): short, faint brushed wisps of air riding over the ground downwind
	- **Carried** (`Carried`): leaves torn from the plants around you, grass blades and paper off the ground, and an arena's `Adrift` kinds anywhere outdoors. A kind is a module in `EnvironmentLibrary/Carried`, torn from what is nearby
	- **Dust** (`Dust`): low sheets skimming bare ground, in the ground's own colour. `Sheets` draws these and the gusts
	- **Dirt** (`Dirt`): soft dust a gust lifts off a patch of sand or dirt, which drifts and fades
	- **Air** (`Air`): a quiet bed that swells as a gust passes the camera
	- **Shelter** (`Probe.Open`): under a low roof the air is muffled, and nothing starts under one or goes through a wall. An arena's `Shelters` are walled places gusts barely reach (`Shelters`)
	- **Strength** is the wind contract's `WindSpeed` and `WindPower`, so weathers and an arena's `Sky.Wind` drive it with nothing more to set
]]
local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Jloader = require(ReplicatedStorage:WaitForChild("JLoader"))

local EnvironmentLibrary = require("@game/ReplicatedStorage/Libraries/EnvironmentLibrary")

local Air = require("@self/Air")
local Carried = require("@self/Carried")
local Config = require("@self/Config")
local Dirt = require("@self/Dirt")
local Dust = require("@self/Dust")
local Gusts = require("@self/Gusts")
local Probe = require("@self/Probe")
local Sheets = require("@self/Sheets")
local Shelters = require("@self/Shelters")
local Types = require("@self/Types")

local Wind = {}

local Attributes = EnvironmentLibrary.Attributes

local function sample(): Types.Air?
	local camera = workspace.CurrentCamera
	local heading = workspace:GetAttribute(Attributes.WindDirection)
	local speed = workspace:GetAttribute(Attributes.WindSpeed)
	local power = workspace:GetAttribute(Attributes.WindPower)

	if not camera or typeof(heading) ~= "Vector3" or type(speed) ~= "number" or type(power) ~= "number" then return nil end

	local WindFronts = Jloader.GlobalFunctions.WindFronts
	local eye = camera.CFrame.Position
	local clock = WindFronts.Clock()

	return {
		Eye = eye,
		Ear = camera.Focus.Position,
		Look = camera.CFrame.LookVector,
		Heading = heading,
		Speed = speed,
		Power = power,
		Clock = clock,
		Front = WindFronts.At(eye.X, eye.Z, clock),
		Pace = math.clamp(speed / Config.Full, Config.Slowest, Config.Fastest) * WindFronts.Calm(eye.X, eye.Z) * Jloader.GlobalFunctions.Detail.Lerp(Config.Least, 1),
	}
end

local function step(delta: number)
	local air = sample()
	if not air then return end

	debug.profilebegin("Wind")

	Sheets.Rest(air)
	Shelters.Step(workspace:GetAttribute(Attributes.Arena), delta)

	local open = Probe.Open(air.Ear, delta)
	local blowing = workspace:GetAttribute(Attributes.Arena) ~= nil and not Probe.Wet(air.Eye)

	Gusts.Step(air, delta, blowing)
	Carried.Step(air, delta, blowing)
	Dust.Step(air, delta, blowing)
	Dirt.Step(air, delta, blowing)
	Air.Step(air, delta, if blowing then open else -1)

	debug.profileend()
end

local function preload()
	local list = {}
	local lists = {}

	for _, sheet in { Config.Gusts.Sheet, Config.Dust.Sheet } do
		table.insert(lists, sheet.Images)
		table.insert(lists, sheet.Left or {})
	end

	Sheets.Keep(lists)
	table.insert(lists, Carried.Images())
	table.insert(lists, Dirt.Images())

	for _, images in lists do
		for _, image in images do
			local label = Instance.new("ImageLabel")
			label.Image = image
			table.insert(list, label)
		end
	end

	ContentProvider:PreloadAsync(list)
end

function Wind.Run()
	task.spawn(preload)
	RunService.RenderStepped:Connect(step)
end

function Wind.Counts(): { [string]: number }
	return { Gusts = Gusts.Count(), Carried = Carried.Count(), Dust = Dust.Count(), Dirt = Dirt.Count() }
end

return Wind
