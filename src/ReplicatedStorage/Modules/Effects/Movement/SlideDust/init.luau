--[[@
	**SlideDust** (`Movement.SlideDust`, ClientEffects): the dust kicked up under a slide, on every client.
	- **Started and stopped** by `SlideComponent` through `AttackService:BroadcastVisual`, with `{ Character, On }`.
	- **Placed every frame** on the floor under the body: the part sits under the character with its `Start` attachment on the floor ahead, facing the way the body travels and tilted to the slope.
	- **Recoloured** as the slide crosses floors: every `Recolor` emitter takes the floor's colour.
	- **Off the floor** (over a ledge), or with water over it, its emitters and beams pause until there is dry floor again.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Ground = require("@game/ReplicatedStorage/Modules/Client/Controllers/Character/FootstepHandler/Surface/Ground")

local Config = require("@self/Config")
local Types = require("@self/Types")

local worn: { [Model]: Types.Worn } = setmetatable({}, { __mode = "k" }) :: any
local warned = false

local function find(root: Instance, path: { string }): Instance?
	local found: Instance? = root

	for _, segment in path do
		found = found and found:FindFirstChild(segment)
	end

	return found
end

local function flat(vector: Vector3): Vector3
	return Vector3.new(vector.X, 0, vector.Z)
end

local function show(entry: Types.Worn, on: boolean)
	if entry.Shown == on then return end

	entry.Shown = on

	for _, emitter in entry.Emitters do
		emitter.Enabled = on
	end

	for _, beam in entry.Beams do
		beam.Enabled = on
	end
end

local function paint(entry: Types.Worn, color: Color3)
	local now = os.clock()
	if now - entry.Painted < Config.Repaint or entry.Color == color then return end

	entry.Painted = now
	entry.Color = color

	local sequence = ColorSequence.new(color)

	for _, emitter in entry.Recolors do
		emitter.Color = sequence
	end
end

local function place(entry: Types.Worn)
	local root = entry.Root
	local floor = Ground.Under(root.Position)

	if not floor or floor.Wet then
		show(entry, false)
		return
	end

	local travel = flat(root.AssemblyLinearVelocity)

	if travel.Magnitude >= Config.Turn then
		entry.Facing = travel.Unit
	end

	local up = floor.Normal
	local forward = entry.Facing - up * entry.Facing:Dot(up)
	if forward.Magnitude < 1e-3 then return end

	entry.Part.CFrame = CFrame.lookAt(floor.Position, floor.Position + forward.Unit, up) * CFrame.new(0, entry.Lift, 0)

	paint(entry, floor.Color)
	show(entry, true)
end

local function stop(character: Model)
	local entry = worn[character]
	if not entry then return end

	worn[character] = nil

	if entry.Connection then
		entry.Connection:Disconnect()
	end

	show(entry, false)
	task.delay(Config.Linger, entry.Part.Destroy, entry.Part)
end

local function start(character: Model)
	if worn[character] then return end

	local root = character:FindFirstChild("HumanoidRootPart")
	local template = find(ReplicatedStorage, Config.Asset)
	if not root or not root:IsA("BasePart") then return end

	if not template or not template:IsA("BasePart") then
		if not warned then
			warned = true
			warn(`[SlideDust] No part at ReplicatedStorage.{table.concat(Config.Asset, ".")}, so slides kick up nothing`)
		end

		return
	end

	local part = template:Clone()
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Transparency = 1

	local anchor = part:FindFirstChild(Config.Start)
	local emitters: { ParticleEmitter } = {}
	local recolors: { ParticleEmitter } = {}
	local beams: { Beam } = {}

	for _, descendant in part:GetDescendants() do
		if descendant:IsA("ParticleEmitter") then
			table.insert(emitters, descendant)

			if descendant.Name == Config.Recolor then
				table.insert(recolors, descendant)
			end
		elseif descendant:IsA("Beam") then
			table.insert(beams, descendant)
		end
	end

	local entry: Types.Worn = {
		Part = part,
		Root = root,
		Emitters = emitters,
		Recolors = recolors,
		Beams = beams,
		Lift = if anchor and anchor:IsA("Attachment") then -anchor.Position.Y else part.Size.Y / 2,
		Facing = flat(root.CFrame.LookVector),
		Color = nil,
		Painted = -math.huge,
		Began = os.clock(),
		Shown = true,
		Connection = nil,
	}

	show(entry, false)
	worn[character] = entry
	place(entry)
	part.Parent = find(workspace, Config.Parent) or workspace

	entry.Connection = RunService.RenderStepped:Connect(function()
		if not root.Parent or not character.Parent or os.clock() - entry.Began > Config.Timeout then
			stop(character)
			return
		end

		place(entry)
	end)
end

return function(info: Types.Info)
	if type(info) ~= "table" then return end

	local character = info.Character
	if typeof(character) ~= "Instance" or not character:IsA("Model") then return end

	if info.On == true then
		start(character)
	else
		stop(character)
	end
end
