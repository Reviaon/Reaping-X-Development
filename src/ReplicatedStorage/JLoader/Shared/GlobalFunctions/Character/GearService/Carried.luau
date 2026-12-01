local Players = game:GetService("Players")

local Config = require("./Config")

type Refresh = (player: Player) -> ()
type Embodied = (player: Player, character: Model) -> ()

local Carried = {}

local function watch(place: Instance, changed: () -> ())
	local function moved(child: Instance)
		if child:IsA("Tool") then
			changed()
		end
	end

	place.ChildAdded:Connect(moved)
	place.ChildRemoved:Connect(moved)
end

local function whole(character: Model): boolean
	for _, name in Config.BodyLimbs do
		if not character:WaitForChild(name, Config.BodyTimeout) then return false end
	end

	return true
end

function Carried.Track(player: Player, refresh: Refresh, embodied: Embodied?)
	local function changed()
		task.defer(function()
			if player.Parent then
				refresh(player)
			end
		end)
	end

	local function adopt(child: Instance)
		if child:IsA("Backpack") then
			watch(child, changed)
			changed()
		end
	end

	local function body(character: Model)
		watch(character, changed)

		if embodied then
			task.spawn(embodied, player, character)
		end

		if whole(character) then
			changed()
		end
	end

	player.ChildAdded:Connect(adopt)
	player.CharacterAdded:Connect(body)

	for _, child in player:GetChildren() do
		adopt(child)
	end

	if player.Character then
		task.spawn(body, player.Character)
	end
end

function Carried.Follow(refresh: Refresh, embodied: Embodied?)
	local function follow(player: Player)
		Carried.Track(player, refresh, embodied)
	end

	Players.PlayerAdded:Connect(follow)

	for _, player in Players:GetPlayers() do
		follow(player)
	end
end

function Carried.Tools(place: Instance?): { Tool }
	local tools: { Tool } = {}

	if place then
		for _, child in place:GetChildren() do
			if child:IsA("Tool") then
				table.insert(tools, child)
			end
		end
	end

	return tools
end

return Carried
