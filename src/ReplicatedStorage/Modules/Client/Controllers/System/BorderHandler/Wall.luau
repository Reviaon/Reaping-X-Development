local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Border = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Border")

local Config = require("./Config")

local Wall = {}

local player = Players.LocalPlayer
local lastPoint: Vector3? = nil
local lastAt = -math.huge

local function body(): (BasePart?, Humanoid?)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")

	if not root or not root:IsA("BasePart") or not humanoid or humanoid.Health <= 0 then return nil, nil end

	return root, humanoid
end

local function hold(): ()
	local root = body()
	if not root then return end

	local centre, radius = Border.At()
	if not centre or not radius then return end

	local offset = root.Position - centre
	local distance = offset.Magnitude
	if distance < 1e-3 then return end

	local wall = Config.Wall
	local gap = radius - distance
	if gap > wall.Margin or gap < -wall.Catch then return end

	local outward = offset / distance
	local velocity = root.AssemblyLinearVelocity
	local out = velocity:Dot(outward)

	if out > 0 then
		root.AssemblyLinearVelocity = velocity - outward * out
	end

	if gap < wall.Margin then
		root.CFrame -= outward * (wall.Margin - gap)
	end

	local now = os.clock()

	if now - lastAt >= wall.Every then
		local point = centre + outward * radius

		lastAt = now
		lastPoint = point
		Border.Pulse(point, "Body", 1)
	end
end

function Wall.Shown(position: Vector3): boolean
	local wall = Config.Wall
	return lastPoint ~= nil and os.clock() - lastAt <= wall.MatchTime and (position - lastPoint).Magnitude <= wall.Match
end

function Wall.Follow()
	RunService.PreSimulation:Connect(hold)
end

return Wall
