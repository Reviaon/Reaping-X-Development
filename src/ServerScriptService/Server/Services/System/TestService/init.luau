local Players = game:GetService("Players")
local Jloader = require("@game/ReplicatedStorage/JLoader")

local Config = require("@self/Config")
local Hold = require("@self/Hold")
local Types = require("@self/Types")

local TestService = Jloader.CreateService({ Name = script.Name })

TestService.Changed = Jloader.GlobalFunctions.Signal.new()

function TestService:Enabled(): boolean
	return workspace:GetAttribute(Config.Attribute) == true
end

function TestService:SetEnabled(enabled: boolean)
	workspace:SetAttribute(Config.Attribute, enabled)

	if not enabled then
		Hold.Stop()
	end

	self.Changed:Fire(enabled)
end

function TestService:LoadMatch(name: string): (boolean, string?)
	local EnvironmentService = Jloader.GetService("EnvironmentService")
	local MapService = Jloader.GetService("MapService")
	local arena = EnvironmentService:ArenaOf(name)

	if not arena then
		return false, `"{name}" is not an arena`
	elseif not arena.Map then
		return false, `{name} has no map to stand on`
	end

	local problem = MapService:Problem(arena.Map)
	if problem then return false, problem end

	for _, player in Players:GetPlayers() do
		local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")

		if not humanoid or humanoid.Health <= 0 then
			task.spawn(player.LoadCharacter, player)
		end
	end

	if not EnvironmentService:SetArena(name) then
		return false, `{name} could not be started`
	end

	local TributeService = Jloader.GetService("TributeService")

	for _, player in Players:GetPlayers() do
		TributeService:Enter(player, name)
	end

	Jloader.GetService("BorderService"):Establish(name)
	Jloader.GetService("FeatureService"):Start(name)

	return true, nil
end

function TestService:Init()
	workspace:SetAttribute(Config.Attribute, Config.Enabled)

	local MapService = Jloader.GetService("MapService")

	MapService.Anchored:Connect(function(_name: string, stands: { Types.Stand })
		if self:Enabled() then
			Hold.Start(MapService:Lineup(stands))
		end
	end)

	MapService.Reused:Connect(function(_name: string, stands: { Types.Stand })
		if self:Enabled() then
			Hold.Start(MapService:Lineup(stands))
			Hold.Open()
		end
	end)

	MapService.Built:Connect(Hold.Open)
end

return TestService
