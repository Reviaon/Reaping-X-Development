local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Jloader = require(ReplicatedStorage:WaitForChild("JLoader"))

local EnvironmentLibrary = require("@game/ReplicatedStorage/Libraries/EnvironmentLibrary")

local Config = require("../Config")
local Sky = require("../Atmosphere/Sky")

local Sway = {}

local Attributes = EnvironmentLibrary.Attributes

local aimed = Vector3.zero

local function push()
	local WindShake = Jloader.GlobalFunctions.WindShake
	local heading = workspace:GetAttribute(Attributes.WindDirection)
	local speed = workspace:GetAttribute(Attributes.WindSpeed)
	local power = workspace:GetAttribute(Attributes.WindPower)

	if typeof(heading) ~= "Vector3" or type(speed) ~= "number" or type(power) ~= "number" or heading.Magnitude < 1e-3 then return end

	local unit = heading.Unit

	if aimed == Vector3.zero or math.deg(math.acos(math.clamp(aimed:Dot(unit), -1, 1))) >= Config.Sway.Turn then
		aimed = unit
	end

	WindShake.Wind(aimed, speed * Config.Sway.Speed, power, Sky.Heading())
	WindShake.Scale = Jloader.GlobalFunctions.Detail.Lerp(Config.Sway.Least, 1)
end

function Sway.Run()
	local WindShake = Jloader.GlobalFunctions.WindShake

	WindShake.Exclude(Config.Sway.Exclude)

	for tag, class in Config.Sway.Classes do
		if class.Distance > 0 then
			WindShake.Watch(tag, class)
		end
	end

	workspace:GetAttributeChangedSignal(Attributes.WindSpeed):Connect(push)
	push()
end

return Sway
