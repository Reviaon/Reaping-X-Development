local Players = game:GetService("Players")

local Jloader = require("@game/ReplicatedStorage/JLoader")

local Config = require("./Config")
local Types = require("./Types")

local Hold = {}

local lineup: Types.Lineup? = nil
local holding = false
local starts = 0
local held: { [BasePart]: number } = {}
local connections: { RBXScriptConnection } = {}

local function release(root: BasePart, placedAt: number)
	task.delay(math.max(0, placedAt + Config.Settle - os.clock()), function()
		if held[root] == placedAt then
			held[root] = nil
			root.Anchored = false
		end
	end)
end

local function place(player: Player, character: Model)
	local mine, from = starts, lineup
	if not from or Jloader.GetService("OpeningService"):Expects(player) then return end

	local root = character:WaitForChild("HumanoidRootPart", 5)
	if not root or not root:IsA("BasePart") then return end
	task.wait()

	if starts ~= mine then return end

	local seat = from:Take(player)
	if not seat or not seat.Stand.Platform:IsDescendantOf(workspace) then return end

	local spot = from:Spot(player, character)
	if not spot then return end

	root.Anchored = true
	held[root] = os.clock()

	pcall(player.RequestStreamAroundAsync, player, spot.Position, Config.StreamTimeout)

	if character.Parent and held[root] and starts == mine then
		character:PivotTo(spot)
		held[root] = os.clock()
	end

	if not holding and held[root] then
		release(root, held[root])
	end
end

local function follow(player: Player)
	table.insert(connections, player.CharacterAdded:Connect(function(character: Model)
		place(player, character)
	end))
end

function Hold.Start(next: Types.Lineup)
	Hold.Stop()
	if #next.Stands == 0 then return end

	lineup = next
	holding = true
	starts += 1

	for _, player in Players:GetPlayers() do
		follow(player)

		if player.Character then
			task.spawn(place, player, player.Character)
		end
	end

	table.insert(connections, Players.PlayerAdded:Connect(follow))

	table.insert(connections, Players.PlayerRemoving:Connect(function(player: Player)
		next:Leave(player)
	end))
end

function Hold.Open()
	holding = false

	for root, placedAt in held do
		release(root, placedAt)
	end
end

function Hold.Stop()
	lineup = nil
	holding = false

	for _, connection in connections do
		connection:Disconnect()
	end

	table.clear(connections)

	for root, placedAt in held do
		release(root, placedAt)
	end
end

return Hold
