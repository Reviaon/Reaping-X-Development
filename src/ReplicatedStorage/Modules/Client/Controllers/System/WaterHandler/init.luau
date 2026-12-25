local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Jloader = require(ReplicatedStorage:WaitForChild("JLoader"))
local WaterHandler = Jloader.CreateHandler({ Name = script.Name })

local Foam = require("@self/Foam")
local Limbs = require("@self/Limbs")
local Scroll = require("@self/Scroll")
local Silt = require("@self/Silt")
local Stylized = require("@self/Stylized")
local Underwater = require("@self/Underwater")
local Wade = require("@self/Wade")

function WaterHandler:Load()
	Scroll.Run()
	Stylized.Run()
	Foam.Run()
	Wade.Run()
	Underwater.Run()
	Limbs.Run()
	Silt.Run()
end

function WaterHandler:Under(): boolean
	return Underwater.Under()
end

function WaterHandler:HideSurface(key: any, hidden: boolean)
	Stylized.Hide(key, hidden)
end

return WaterHandler
