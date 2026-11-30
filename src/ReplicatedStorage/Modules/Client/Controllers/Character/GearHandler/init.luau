--[[@
	**GearHandler**: the player's own worn gear (quiver, arrows, sheathed weapons) shuffles as they move
	- **Only here:** each client moves its own character's gear and nobody else's. It writes `Motor6D.Transform`, which never replicates, so to other players it stays still
	- **Steps:** each plant from `FootstepHandler.Planted` kicks every piece down and rocks it, alternating with the foot, harder the faster the wearer moves
	- **Starts, stops, jumps and landings:** gear lags behind changes in the wearer's velocity
	- **Pieces** are the joints `GearService` tags; each names the `Config.Profiles` entry that moves it (`Sway`). New gear needs no code here
	- A piece that has settled isn't touched again until something kicks it
]]
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Jloader = require("@game/ReplicatedStorage/JLoader")
local GearHandler = Jloader.CreateHandler({ Name = script.Name })

local GearConfig = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Character/GearService/Config")

local Config = require("@self/Config")
local Sway = require("@self/Sway")
local Types = require("@self/Types")

local pieces: { [Instance]: Types.Piece } = {}
local lastRoot: BasePart? = nil
local lastVelocity = Vector3.zero
local random = Random.new()
local started = false

local function adopt(joint: Instance)
	local character = Players.LocalPlayer.Character
	if not character or not joint:IsA("Motor6D") or not joint:IsDescendantOf(character) then return end

	local name = joint:GetAttribute(GearConfig.SwayAttribute)
	local profile = if typeof(name) == "string" then Config.Profiles[name] else nil

	if profile then
		pieces[joint] = Sway.Piece(joint, profile)
	end
end

local function drop(joint: Instance)
	pieces[joint] = nil
end

local function embody()
	table.clear(pieces)

	for _, joint in CollectionService:GetTagged(GearConfig.SwayTag) do
		adopt(joint)
	end
end

local function stepped(character: Model, leg: BasePart, speed: number)
	if character ~= Players.LocalPlayer.Character then return end

	local pace = math.clamp((speed - Config.Slow) / (Config.Fast - Config.Slow), 0, 1)
	local strength = math.lerp(Config.SlowStrength, 1, pace) * (1 + random:NextNumber(-1, 1) * Config.Variance)
	local side = if leg.Name == Config.LeftLeg then 1 else -1

	for _, piece in pieces do
		Sway.Step(piece, side, strength)
	end
end

local function velocityChange(): Vector3
	local character = Players.LocalPlayer.Character
	local found = character and character:FindFirstChild("HumanoidRootPart")
	local root = if found and found:IsA("BasePart") then found else nil
	local velocity = if root then root.AssemblyLinearVelocity else Vector3.zero
	local change = if root and root == lastRoot then velocity - lastVelocity else Vector3.zero

	lastRoot, lastVelocity = root, velocity

	return if change.Magnitude > Config.MaxChange then change.Unit * Config.MaxChange else change
end

local function update()
	local change = velocityChange()
	local moved = change.Magnitude > Config.MinChange

	for _, piece in pieces do
		if moved then
			Sway.Lag(piece, change)
		end

		Sway.Pose(piece)
	end
end

function GearHandler:Load()
	if started then return end
	started = true

	CollectionService:GetInstanceAddedSignal(GearConfig.SwayTag):Connect(adopt)
	CollectionService:GetInstanceRemovedSignal(GearConfig.SwayTag):Connect(drop)
	Players.LocalPlayer.CharacterAdded:Connect(embody)
	embody()

	Jloader.GetHandler("FootstepHandler").Planted:Connect(stepped)
	RunService.PreSimulation:Connect(update)
end

return GearHandler
