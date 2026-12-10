local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Jloader = require(ReplicatedStorage:WaitForChild("JLoader"))
local WaterHandler = Jloader.CreateHandler({ Name = script.Name })

local Foam = require("@self/Foam")
local Scroll = require("@self/Scroll")

function WaterHandler:Load()
	Scroll.Run()
	Foam.Run()
end

return WaterHandler
