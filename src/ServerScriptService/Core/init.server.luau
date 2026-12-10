--@ Services
local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

--@ Import
local JLoader = require(ReplicatedStorage:WaitForChild("JLoader"))

local ServiceList = {}

local function collectServices(parent)
	for _, child in ipairs(parent:GetChildren()) do
		if child:IsA("ModuleScript") then
			table.insert(ServiceList, child)
		elseif child:IsA("Folder") then
			collectServices(child)
		end
	end
end

collectServices(ServerScriptService.Server.Services)

JLoader.LoadServices(ServiceList)
JLoader.Load()
