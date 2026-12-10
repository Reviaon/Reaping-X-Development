local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Jloader = require(ReplicatedStorage:WaitForChild("JLoader"))

local Config = require("../Config")

local Visuals = {}

local active: { [string]: PVInstance } = {}

local function find(root: Instance, path: { string }): Instance?
	local found: Instance? = root

	for _, segment in path do
		found = found and found:FindFirstChild(segment)
	end

	return found
end

local function start(name: string): PVInstance?
	local source = find(ReplicatedStorage, Config.Visuals)
	local template = source and source:FindFirstChild(name)
	local holder = find(workspace, Config.VisualsFolder)

	if not template or not template:IsA("PVInstance") or not holder then
		warn(`[EnvironmentHandler] No ambient VFX "{name}" under {table.concat(Config.Visuals, ".")}`)
		return nil
	end

	local copy = template:Clone()
	copy.Parent = holder
	Jloader.GlobalFunctions.ForgeVFX.enable(copy)

	return copy
end

local function stop(copy: PVInstance)
	Jloader.GlobalFunctions.ForgeVFX.disable(copy)
	task.delay(Config.VisualLinger, copy.Destroy, copy)
end

function Visuals.Set(names: { string }?)
	local list: { string } = names or {}
	local wanted: { [string]: boolean } = {}

	for _, name in list do
		wanted[name] = true
		active[name] = active[name] or start(name)
	end

	for name, copy in active do
		if not wanted[name] then
			stop(copy)
			active[name] = nil
		end
	end
end

function Visuals.Follow(at: CFrame)
	for _, copy in active do
		copy:PivotTo(at)
	end
end

return Visuals
