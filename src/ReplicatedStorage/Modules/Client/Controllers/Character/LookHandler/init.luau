local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Jloader = require("@game/ReplicatedStorage/JLoader")
local LookHandler = Jloader.CreateHandler({ Name = script.Name })

local Detail = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Detail")
local PairSceneService = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Combat/PairSceneService")

local Config = require("@self/Config")
local Neck = require("@self/Neck")
local Relay = require("@self/Relay")
local Types = require("@self/Types")

local heads: { [Model]: Types.Head } = setmetatable({}, { __mode = "k" }) :: any
local started = false

local function headOf(character: Model): Types.Head?
	local head = heads[character]

	if head and Neck.Valid(head, character) then
		return head
	end

	head = Neck.Find(character)
	heads[character] = head

	return head
end

local function held(character: Model): boolean
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then return true end

	for name in Config.Off do
		if character:GetAttribute(name) == true then return true end
	end

	return PairSceneService.IsInScene(character)
end

local function step(dt: number)
	local camera = workspace.CurrentCamera
	if not camera then return end

	local me = Players.LocalPlayer
	local reach = Detail.Lerp(Config.Range * Config.LeastRange, Config.Range)

	for _, player in Players:GetPlayers() do
		local character = player.Character
		local head = character and headOf(character)
		if not character or not head then continue end

		local direction: Vector3? = nil

		if player == me then
			direction = camera.CFrame.LookVector
			Relay.Send(Relay.Look(head.Root, direction))
		elseif (head.Root.Position - camera.CFrame.Position).Magnitude <= reach then
			local look = character:GetAttribute(Config.Attribute)
			direction = if typeof(look) == "Vector2" then Neck.FromLook(head.Root, look) else nil
		elseif head.Weight == 0 then
			continue
		end

		if direction and held(character) then
			direction = nil
		end

		Neck.Step(head, direction, dt)
	end
end

function LookHandler:Load()
	if started then return end
	started = true

	RunService.PreSimulation:Connect(step)
end

return LookHandler
