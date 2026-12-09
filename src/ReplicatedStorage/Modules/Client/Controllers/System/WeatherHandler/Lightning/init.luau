local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Jloader = require(ReplicatedStorage:WaitForChild("JLoader"))

local Config = require("./Config")
local Types = require("./Types")

local Bolts = require("@self/Bolts")
local Impact = require("@self/Impact")

local Lightning = {}

local settings: Types.LightningSettings = Config.Lightning
local host: Folder? = nil
local listening: RBXScriptConnection? = nil
local level = 0

local function find(root: Instance, path: { string }): Instance?
	local found: Instance? = root

	for _, segment in path do
		found = found and found:FindFirstChild(segment)
	end

	return found
end

local function strike(at: any, normal: any, water: any)
	if not host or level <= 0 or typeof(at) ~= "Vector3" then return end

	local sky = Bolts.Strike(at, settings)
	Impact.Hit(at, if typeof(normal) == "Vector3" then normal else Vector3.yAxis, water == true, sky, settings)
end

function Lightning.Start(given: { [string]: any }): boolean
	local merged = table.clone(Config.Lightning) :: any

	for key, value in given do
		merged[key] = value
	end

	settings = merged

	local kits = find(ReplicatedStorage, Config.Kits)
	local kit = kits and kits:FindFirstChild(settings.Kit)
	local folder = find(workspace, Config.Folder)

	if not kit or not folder then
		warn(`[WeatherHandler] No lightning kit "{settings.Kit}" under {table.concat(Config.Kits, ".")}, or no {table.concat(Config.Folder, ".")}`)
		return false
	end

	local made = Instance.new("Folder")
	made.Name = `Lightning_{settings.Kit}`
	made.Parent = folder
	host = made
	level = 0

	Jloader.GlobalFunctions.LightningBolt.OpenCache(Bolts.Parts(settings) * settings.Strikes, made)
	Impact.Open(kit, made, settings)

	if listening then
		listening:Disconnect()
	end

	listening = Jloader.GetService("EnvironmentService").Struck:Connect(strike)

	return true
end

function Lightning.Step(_deltaTime: number, given: number)
	local now = os.clock()

	level = given
	Bolts.Step(now)
	Impact.Step(now, settings)
end

function Lightning.Idle(): boolean
	return Bolts.Idle() and Impact.Idle(os.clock(), settings)
end

function Lightning.Stop()
	local made = host
	host, level = nil, 0

	if listening then
		listening:Disconnect()
		listening = nil
	end

	Bolts.Clear()
	Jloader.GlobalFunctions.LightningBolt.CloseCache()
	Impact.Close()

	if made then
		task.delay(Config.Linger, made.Destroy, made)
	end
end

return Lightning
