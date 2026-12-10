local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Jloader = require(ReplicatedStorage:WaitForChild("JLoader"))

local EnvironmentLibrary = require("@game/ReplicatedStorage/Libraries/EnvironmentLibrary")

local Config = require("../Config")
local Types = require("../Types")
local Place = require("@self/Place")
local Step = require("@self/Step")

local Swarm = {}

local flocks: { [string]: Types.Flock } = {}
local connection: RBXScriptConnection? = nil
local parts: { BasePart } = {}
local frames: { CFrame } = {}
local scatterers: { Vector3 } = {}

local function find(root: Instance, path: { string }): Instance?
	local found: Instance? = root

	for _, segment in path do
		found = found and found:FindFirstChild(segment)
	end

	return found
end

local function home(): Instance?
	local visuals = find(workspace, Config.VisualsFolder)
	if not visuals then return nil end

	local folder = visuals:FindFirstChild(Config.SwarmFolder)

	if not folder then
		folder = Instance.new("Folder")
		folder.Name = Config.SwarmFolder
		folder.Parent = visuals
	end

	return folder
end

local function focus(): Vector3?
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")

	if root and root:IsA("BasePart") then
		return root.Position
	end

	local camera = workspace.CurrentCamera

	return if camera then camera.CFrame.Position else nil
end

local function gather()
	table.clear(scatterers)

	for _, player in Players:GetPlayers() do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")

		if root and root:IsA("BasePart") then
			table.insert(scatterers, root.Position)
		end
	end
end

local function step(delta: number)
	local origin = focus()
	if not origin then return end

	debug.profilebegin("Swarms")

	table.clear(parts)
	table.clear(frames)
	gather()

	for name, flock in flocks do
		local least = Jloader.GlobalFunctions.Detail.Lerp(flock.Def.Least, 1)
		local wanted = math.max(math.floor(flock.Def.Bunches * least + 0.5), 1)
		local crossing = math.floor(flock.Def.Travellers * least + 0.5)

		if not Step.Run(flock, delta, origin, scatterers, wanted, crossing, parts, frames) then
			flock.Folder:Destroy()
			flocks[name] = nil
		end
	end

	if #parts > 0 then
		workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end

	if next(flocks) == nil and connection then
		connection:Disconnect()
		connection = nil
	end

	debug.profileend()
end

local function start(name: string)
	local flock = flocks[name]

	if flock then
		flock.Running = true

		for _, bunch in flock.Bunches do
			bunch.Leaving = false
		end

		return
	end

	local def = EnvironmentLibrary.Swarm(name)
	local assets = find(ReplicatedStorage, Config.Visuals)
	local template = def and assets and assets:FindFirstChild(def.Asset)
	local parent = home()

	if not def or not template or not template:IsA("BasePart") or not parent then
		warn(`[EnvironmentHandler] Swarm "{name}" has no definition, no part "{def and def.Asset}" under {table.concat(Config.Visuals, ".")}, or nowhere to live`)
		return
	end

	local folder = Instance.new("Folder")
	folder.Name = name
	folder.Parent = parent

	flocks[name] = {
		Name = name,
		Def = def,
		Template = template,
		Folder = folder,
		Running = true,
		Bunches = {},
		Travellers = {},
		Records = {},
		Cache = {},
		Rng = Random.new(),
	}

	local live = find(workspace, { "World", "Live" })
	local ignore: { Instance } = { parent }

	if live then
		table.insert(ignore, live)
	end

	Place.Ignore(ignore)

	if not connection then
		connection = RunService.RenderStepped:Connect(step)
	end
end

function Swarm.Set(names: { string }, weather: boolean)
	local keep: { [string]: boolean } = {}

	for _, name in names do
		local def = EnvironmentLibrary.Swarm(name)

		if def and not (def.ClearOnly and weather) then
			keep[name] = true
			start(name)
		end
	end

	for name, flock in flocks do
		if not keep[name] then
			flock.Running = false
		end
	end
end

function Swarm.Active(): { string }
	local list = {}

	for name, flock in flocks do
		if flock.Running then
			table.insert(list, name)
		end
	end

	return list
end

return Swarm
