local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Jloader = require(ReplicatedStorage:WaitForChild("JLoader"))

local EnvironmentLibrary = require("@game/ReplicatedStorage/Libraries/EnvironmentLibrary")

local Config = require("../Config")
local Types = require("../Types")
local Critter = require("@self/Critter")

type Critter = Types.Critter

local Wildlife = {}

local critters: { [number]: Critter } = {}
local folder: Instance? = nil
local connection: RBXScriptConnection? = nil

local function find(root: Instance, path: { string }): Instance?
	local found: Instance? = root

	for _, segment in path do
		found = found and found:FindFirstChild(segment)
	end

	return found
end

local function home(): Instance?
	if folder and folder.Parent then return folder end

	local visuals = find(workspace, Config.VisualsFolder)
	if not visuals then return nil end

	folder = visuals:FindFirstChild(Config.WildlifeFolder)

	if not folder then
		local made = Instance.new("Folder")
		made.Name = Config.WildlifeFolder
		made.Parent = visuals
		folder = made
	end

	return folder
end

local function template(name: string): Model?
	local models = find(ReplicatedStorage, Config.WildlifeModels)
	local model = models and models:FindFirstChild(name)

	return if model and model:IsA("Model") and model.PrimaryPart then model else nil
end

local function add(op: { any })
	local id = op[2]
	if critters[id] then return end

	local def = EnvironmentLibrary.Wildlife(op[3])
	local model = template(op[4])
	local parent = home()

	if not def or not model or not parent then
		warn(`[EnvironmentHandler] Wildlife "{op[3]}" is missing its definition, its model "{op[4]}" or World.Visuals`)
		return
	end

	critters[id] = Critter.new(id, op[3], def, model, op[5], op[6], op[7], op[8], parent)
end

local function receive(ops: { { any } })
	for _, op in ops do
		if op[1] == "A" then
			add(op)
			continue
		end

		local critter = critters[op[2]]
		if not critter then continue end

		if op[1] == "L" then
			critter.Leaving = true
		else
			Critter.Apply(critter, op)
		end
	end
end

local function step(delta: number)
	debug.profilebegin("Wildlife")

	local camera = workspace.CurrentCamera
	local eye = camera and camera.CFrame.Position

	for id, critter in critters do
		local near = eye ~= nil and (critter.Body.Position - eye).Magnitude <= critter.Def.Show

		Critter.Fade(critter, if critter.Leaving or not near then 0 else 1, delta)

		if critter.Leaving and critter.Alpha <= 0 then
			Critter.Destroy(critter)
			critters[id] = nil
			continue
		end

		Critter.Step(critter, delta)
	end

	debug.profileend()
end

function Wildlife.Start()
	if connection then return end

	local remote = Jloader.GetService("EnvironmentService").WildlifeSync

	remote:Connect(receive)
	remote:Fire()

	connection = RunService.Heartbeat:Connect(step)
end

function Wildlife.Active(): { string }
	local seen: { [string]: boolean } = {}
	local list = {}

	for _, critter in critters do
		if not critter.Leaving and not seen[critter.Kind] then
			seen[critter.Kind] = true
			table.insert(list, critter.Kind)
		end
	end

	table.sort(list)

	return list
end

function Wildlife.Count(): number
	local count = 0

	for _ in critters do
		count += 1
	end

	return count
end

return Wildlife
