local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require("./Config")
local Types = require("./Types")

local Rig = {}

type Prototype = { Model: Model, Stretcher: Model, Turn: CFrame, Stow: CFrame }

local prototype: Prototype? = nil

local function find(root: Instance, path: { string }): Instance?
	local found: Instance? = root

	for _, segment in path do
		found = found and found:FindFirstChild(segment)
	end

	return found
end

local function loosen(model: Instance)
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.Anchored = false
			part.CanCollide = false
			part.CanQuery = false
			part.CanTouch = false
			part.Massless = true
		end
	end
end

local function handle(name: string, at: CFrame, parent: Instance): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = Vector3.one * 0.2
	part.Transparency = 1
	part.Anchored = false
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Massless = true
	part.CFrame = at
	part.Parent = parent

	return part
end

local function weldAll(model: Instance, to: BasePart)
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") and part ~= to then
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = to
			weld.Part1 = part
			weld.Parent = part
		end
	end
end

local function spinner(name: string, rotor: Model, root: BasePart, axis: Vector3): Motor6D
	local frame = rotor:GetBoundingBox()
	local up = if math.abs(axis.Y) < 0.9 then Vector3.yAxis else Vector3.xAxis
	local across = (up - axis * up:Dot(axis)).Unit
	local hub = handle(name .. "Hub", CFrame.fromMatrix(frame.Position, axis, across), rotor)

	weldAll(rotor, hub)

	local motor = Instance.new("Motor6D")
	motor.Name = name
	motor.Part0 = root
	motor.Part1 = hub
	motor.C0 = root.CFrame:ToObjectSpace(hub.CFrame)
	motor.Parent = root

	return motor
end

local function thinnest(model: Model): Vector3
	local frame, size = model:GetBoundingBox()

	if size.X <= size.Y and size.X <= size.Z then return frame.RightVector end
	if size.Y <= size.Z then return frame.UpVector end

	return frame.LookVector
end

local function build(): Prototype?
	local source = find(ReplicatedStorage, Config.Model)

	if not source or not source:IsA("Model") then
		warn(`[RetrievalHandler] No {table.concat(Config.Model, ".")} model`)
		return nil
	end

	local names = Config.Names
	local model = source:Clone()
	local pivot = model:GetPivot()
	local stretcher = model:FindFirstChild(names.Stretcher)
	local main = model:FindFirstChild(names.Main)
	local tail = model:FindFirstChild(names.Tail)
	local canopy = model:FindFirstChild(names.Canopy, true)

	if not stretcher or not stretcher:IsA("Model") then
		warn(`[RetrievalHandler] No {names.Stretcher} in the helicopter`)
		return nil
	end

	loosen(model)

	local root = handle("HeliRoot", pivot, model)
	root.Anchored = true
	model.PrimaryPart = root

	local tailFrame = if tail and tail:IsA("Model") then tail:GetBoundingBox() else pivot
	local nose = if canopy and canopy:IsA("BasePart") then canopy.Position else pivot.Position + pivot.LookVector
	local forward = pivot:VectorToObjectSpace(nose - tailFrame.Position) * Vector3.new(1, 0, 1)
	local turn = if forward.Magnitude > 1e-3 then CFrame.lookAt(Vector3.zero, forward.Unit):Inverse() else CFrame.identity

	stretcher.Parent = nil
	local stretchFrame, stretchSize = stretcher:GetBoundingBox()
	local stretchAt = pivot.Rotation + stretchFrame.Position
	local stretchRoot = handle("StretcherRoot", stretchAt, stretcher)
	stretchRoot.Anchored = true
	stretcher.PrimaryPart = stretchRoot
	weldAll(stretcher, stretchRoot)

	local half = stretchSize.Y / 2
	local stow = pivot:ToObjectSpace(stretchAt)

	if main and main:IsA("Model") then
		spinner("MainSpin", main, root, pivot.UpVector)
	end

	if tail and tail:IsA("Model") then
		spinner("TailSpin", tail, root, thinnest(tail))
	end

	for _, child in model:GetChildren() do
		if child:IsA("Model") and child ~= main and child ~= tail then
			weldAll(child, root)
		end
	end

	local winch = Instance.new("Attachment")
	winch.Name = "Winch"
	winch.Position = stow.Position + Vector3.new(0, half, 0)
	winch.Parent = root

	local hook = Instance.new("Attachment")
	hook.Name = "Hook"
	hook.Position = Vector3.new(0, half, 0)
	hook.Parent = stretchRoot

	local cable = Instance.new("Beam")
	cable.Name = "Cable"
	cable.Attachment0 = winch
	cable.Attachment1 = hook
	cable.Width0 = Config.Cable.Width
	cable.Width1 = Config.Cable.Width
	cable.Color = ColorSequence.new(Config.Cable.Color)
	cable.FaceCamera = true
	cable.Segments = 1
	cable.Enabled = false
	cable.Parent = root

	local sound = model:FindFirstChild(names.Sound)

	if sound and sound:IsA("Sound") then
		sound.Parent = root
		sound.RollOffMaxDistance = Config.Sound.RollOff
		sound.RollOffMinDistance = Config.Sound.Near
		sound.Looped = true
	end

	return { Model = model, Stretcher = stretcher, Turn = turn, Stow = stow }
end

function Rig.Spawn(): Types.Rig?
	if not prototype then
		prototype = build()
	end

	local made = prototype
	local folder = find(workspace, Config.Folder)
	if not made or not folder then return nil end

	local model = made.Model:Clone()
	local stretcher = made.Stretcher:Clone()
	local root = model.PrimaryPart :: BasePart
	local stretchRoot = stretcher.PrimaryPart :: BasePart
	local cable = root:FindFirstChild("Cable") :: Beam

	cable.Attachment1 = stretchRoot:FindFirstChild("Hook") :: Attachment

	local sound = root:FindFirstChildWhichIsA("Sound")

	model.Parent = folder
	stretcher.Parent = folder

	return {
		Model = model,
		Root = root,
		Main = root:FindFirstChild("MainSpin") :: Motor6D?,
		Tail = root:FindFirstChild("TailSpin") :: Motor6D?,
		Stretcher = stretcher,
		StretcherRoot = stretchRoot,
		Cable = cable,
		Sound = sound,
		Volume = if sound then sound.Volume else 0,
		Turn = made.Turn,
		Stow = made.Stow,
	}
end

function Rig.Remove(rig: Types.Rig)
	rig.Model:Destroy()
	rig.Stretcher:Destroy()
end

return Rig
