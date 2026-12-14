--[[@
	**DeathCameraHandler**: what a player sees when they die (no on-screen title, Jae)
	- **Pull** (`Config.Pull`): the camera lets go of the player and pulls a little away from their body (further out along the line it was looking, and up), still watching it as it ragdolls, narrowing a little, then hovers there (`Config.Hover`) until the respawn
	- **Blur** (`Config.Blur`): the world blurs as it does
	- **Respawn:** the camera goes straight back to `CameraHandler` on the new body while the blur clears
	- **Owning the camera:** `CameraHandler` stops its loop on death; this one runs after it every frame (`RenderPriority.Camera + 10`) and holds the camera Scriptable until the respawn
]]
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Jloader = require("@game/ReplicatedStorage/JLoader")
local DeathCameraHandler = Jloader.CreateHandler({ Name = script.Name })

local Blur = require("@self/Blur")
local Pull = require("@self/Pull")

local dead = false

local function bodyOf(character: Model): BasePart?
	local part = character:FindFirstChild("Torso") or character:FindFirstChild("HumanoidRootPart")
	return if part and part:IsA("BasePart") then part else nil
end

local function died(character: Model)
	local camera = workspace.CurrentCamera
	dead = true

	Pull.Begin(camera, bodyOf(character))
	Blur.In(camera)
end

local function back()
	if not dead then return end

	local camera = workspace.CurrentCamera
	dead = false

	Pull.Stop(camera)
	Blur.Out(camera)
end

local function watch(character: Model)
	back()

	local humanoid = character:WaitForChild("Humanoid", 10)
	if not humanoid or not humanoid:IsA("Humanoid") then return end

	humanoid.Died:Once(function()
		if Players.LocalPlayer.Character == character then
			died(character)
		end
	end)
end

function DeathCameraHandler:Load()
	local player = Players.LocalPlayer

	player.CharacterAdded:Connect(watch)

	if player.Character then
		task.spawn(watch, player.Character)
	end

	RunService:BindToRenderStep(script.Name, Enum.RenderPriority.Camera.Value + 10, function()
		if dead then
			Pull.Step(workspace.CurrentCamera)
		end
	end)
end

return DeathCameraHandler
