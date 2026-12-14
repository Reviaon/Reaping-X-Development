local Players = game:GetService("Players")
local Jloader = require("@game/ReplicatedStorage/JLoader")

local TributeService = Jloader.CreateService({
	Name = script.Name,
	Signals = {
		Remote = { "Cannon" },
	},
})

local Config = require("@self/Config")
local Types = require("@self/Types")

TributeService.Died = Jloader.GlobalFunctions.Signal.new()
TributeService.Entered = Jloader.GlobalFunctions.Signal.new()
TributeService.Left = Jloader.GlobalFunctions.Signal.new()

local living: Types.Living = {}
local watches: { [Player]: Types.Watch } = {}

local function publish(arena: string)
	workspace:SetAttribute(Config.CountPrefix .. arena, TributeService:Count(arena))
end

local function drop(player: Player): string?
	local watch = watches[player]
	if not watch then return nil end

	watches[player] = nil
	watch.Died:Disconnect()

	local tributes = living[watch.Arena]
	if tributes then
		tributes[player] = nil
	end

	publish(watch.Arena)
	return watch.Arena
end

local function humanoidOf(character: Model?): Humanoid?
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	return if humanoid and humanoid.Health > 0 then humanoid else nil
end

local function died(player: Player)
	local arena = drop(player)
	if not arena then return end

	TributeService:Announce(arena)
	TributeService.Died:Fire(player, arena, TributeService:Count(arena))
end

function TributeService:Count(arena: string): number
	local count = 0

	for _ in living[arena] or {} do
		count += 1
	end

	return count
end

function TributeService:Tributes(arena: string): { Player }
	local list = {}

	for player in living[arena] or {} do
		table.insert(list, player)
	end

	return list
end

function TributeService:ArenaOf(player: Player): string?
	local arena = player:GetAttribute(Config.Attribute)
	return if typeof(arena) == "string" then arena else nil
end

function TributeService:IsAlive(player: Player): boolean
	return watches[player] ~= nil
end

function TributeService:Announce(arena: string)
	self.Cannon:FireFilter(function(listener: Player)
		return self:ArenaOf(listener) == arena
	end, arena)
end

function TributeService:Enter(player: Player, arena: string)
	drop(player)
	player:SetAttribute(Config.Attribute, arena)
	publish(arena)

	local humanoid = humanoidOf(player.Character)
	if not humanoid then return end

	living[arena] = living[arena] or {}
	living[arena][player] = true

	watches[player] = {
		Arena = arena,
		Died = humanoid.Died:Once(function()
			died(player)
		end),
	}

	publish(arena)
	TributeService.Entered:Fire(player, arena, player.Character)
end

function TributeService:Leave(player: Player)
	drop(player)
	player:SetAttribute(Config.Attribute, nil)
	TributeService.Left:Fire(player, player.Character)
end

local function spawned(player: Player, character: Model)
	if not Config.JoinOnSpawn then return end

	local arena = Jloader.GetService("EnvironmentService"):Arena()
	if not arena or not character:WaitForChild("Humanoid", Config.SpawnWait) then return end
	if player.Character ~= character then return end

	TributeService:Enter(player, arena)
end

local function joined(player: Player)
	player.CharacterAdded:Connect(function(character)
		spawned(player, character)
	end)

	player.CharacterRemoving:Connect(function()
		drop(player)
	end)

	if player.Character then
		task.spawn(spawned, player, player.Character)
	end
end

function TributeService:Init()
	Players.PlayerAdded:Connect(joined)

	for _, player in Players:GetPlayers() do
		joined(player)
	end

	Players.PlayerRemoving:Connect(function(player)
		local arena = drop(player)

		if arena and Config.QuitFires then
			self:Announce(arena)
		end
	end)

	Jloader.GetService("EnvironmentService").ArenaChanged:Connect(function(arena: string)
		for _, player in Players:GetPlayers() do
			self:Enter(player, arena)
		end
	end)
end

return TributeService
