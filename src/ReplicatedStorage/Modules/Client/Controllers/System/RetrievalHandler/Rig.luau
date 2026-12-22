local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Carrier = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Carrier")

local Config = require("./Config")
local Types = require("./Types")

local Rig = {}

type Prototype = { Model: Model, Claw: Model, Stow: CFrame, Cables: Types.CableRest? }

local prototype: Prototype? = nil

local function find(root: Instance, path: { string }): Instance?
	local found: Instance? = root

	for _, segment in path do
		found = found and found:FindFirstChild(segment)
	end

	return found
end

local function parts(root: Instance, name: string): { BasePart }
	local found = {}

	for _, descendant in root:GetDescendants() do
		if descendant.Name == name and descendant:IsA("BasePart") then
			table.insert(found, descendant)
		end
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
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Massless = true
	part.CFrame = at
	part.Parent = parent

	return part
end

local function weld(part: BasePart, to: BasePart)
	local made = Instance.new("WeldConstraint")
	made.Part0 = to
	made.Part1 = part
	made.Parent = part
end

local function middle(found: { BasePart }): Vector3
	local sum = Vector3.zero

	for _, part in found do
		sum += part:GetPivot().Position
	end

	return sum / #found
end

local function hinge(name: string, base: BasePart, moving: BasePart, square: CFrame?)
	local at = moving:GetPivot().Position
	local frame = base.CFrame.Rotation + at

	local motor = Instance.new("Motor6D")
	motor.Name = name
	motor.Part0 = base
	motor.Part1 = moving
	motor.C0 = base.CFrame:ToObjectSpace(frame)
	motor.C1 = if square then moving.PivotOffset * square.Rotation:ToObjectSpace(base.CFrame.Rotation) else moving.CFrame:ToObjectSpace(frame)
	motor:SetAttribute("Side", if base.CFrame:PointToObjectSpace(at).X >= 0 then 1 else -1)
	motor.Parent = base
end

local function joints(root: Instance, name: string): { Types.Joint }
	local found: { Types.Joint } = {}

	for _, motor in root:GetDescendants() do
		if motor:IsA("Motor6D") and motor.Name == name then
			table.insert(found, { Motor = motor, Side = motor:GetAttribute("Side") :: number })
		end
	end

	return found
end

local function facing(model: Model, pivot: CFrame): Vector3
	local nose, tail = parts(model, Config.Names.Nose)[1], parts(model, Config.Names.Tail)[1]
	local forward = if nose and tail then nose.Position - tail.Position else pivot.LookVector
	local level = forward - pivot.UpVector * forward:Dot(pivot.UpVector)

	return if level.Magnitude > 1e-3 then level.Unit else pivot.LookVector
end

local function turret(model: Model, root: BasePart, mounted: { [BasePart]: boolean })
	local names = Config.Names
	local traverse, elevation = parts(model, names.Traverse)[1], parts(model, names.Elevation)[1]
	if not traverse or not elevation then return end

	hinge("Traverse", root, traverse)
	hinge("Elevation", traverse, elevation)
	mounted[traverse], mounted[elevation] = true, true

	for _, hub in { traverse, elevation } do
		for _, part in (hub.Parent :: Instance):GetChildren() do
			if part:IsA("BasePart") and not mounted[part] then
				weld(part, hub)
				mounted[part] = true
			end
		end
	end
end

local function winch(model: Model, root: BasePart, mounted: { [BasePart]: boolean })
	local names = Config.Names.Table
	local frame = parts(model, names[1])[1]
	if not frame then return end

	hinge("Table", root, frame)
	mounted[frame] = true

	for index = 2, #names do
		for _, part in parts(model, names[index]) do
			weld(part, frame)
			mounted[part] = true
		end
	end
end

local function grabber(claw: Model, pivot: CFrame, forward: Vector3): BasePart?
	local jaws = parts(claw, Config.Names.Jaw)
	if #jaws == 0 then return nil end

	local others = claw:GetDescendants()
	local root = handle("ClawRoot", CFrame.lookAt(Vector3.zero, forward, pivot.UpVector) + middle(jaws), claw)
	claw.PrimaryPart = root

	for _, part in others do
		if part:IsA("BasePart") and part.Name ~= Config.Names.Jaw then
			weld(part, root)
		end
	end

	for _, jaw in jaws do
		hinge("Jaw", root, jaw, pivot)
	end

	return root
end

local function stretched(cables: BasePart, root: BasePart, claw: BasePart): Types.CableRest
	local up = root.CFrame.UpVector * (cables.Size.Y / 2)

	return {
		Top = root.CFrame:PointToObjectSpace(cables.Position + up),
		Bottom = claw.CFrame:PointToObjectSpace(cables.Position - up),
		Turn = claw.CFrame.Rotation:ToObjectSpace(cables.CFrame.Rotation),
		Size = cables.Size,
	}
end

local function build(): Prototype?
	local names = Config.Names
	local source = find(ReplicatedStorage, Config.Model)

	if not source or not source:IsA("Model") then
		warn(`[RetrievalHandler] No {table.concat(Config.Model, ".")} model`)
		return nil
	end

	local model = source:Clone()
	model:ScaleTo(Carrier.Config.Scale)
	loosen(model)

	local pivot = model:GetPivot()
	local claw = model:FindFirstChild(names.Claw, true)
	local doors = parts(model, names.Door)

	if not claw or not claw:IsA("Model") or #doors == 0 then
		warn(`[RetrievalHandler] No {names.Claw} or {names.Door} in the helicopter`)
		return nil
	end

	local clawRoot = grabber(claw, pivot, facing(model, pivot))

	if not clawRoot then
		warn(`[RetrievalHandler] No {names.Jaw} in the {names.Claw}`)
		return nil
	end

	claw.Parent = nil

	local drop = pivot.UpVector:Dot(middle(doors) - clawRoot.Position)
	local root = handle("HeliRoot", clawRoot.CFrame + pivot.UpVector * drop, model)
	model.PrimaryPart = root

	local mounted: { [BasePart]: boolean } = { [root] = true }

	for _, door in doors do
		hinge("Door", root, door, pivot)
		mounted[door] = true
	end

	for _, rotor in parts(model, names.Rotor) do
		hinge("Rotor", root, rotor)
		mounted[rotor] = true
	end

	turret(model, root, mounted)
	winch(model, root, mounted)

	local cables = parts(model, names.Cables)[1]
	local rest = if cables then stretched(cables, root, clawRoot) else nil

	if cables then
		cables.Anchored = true
		mounted[cables] = true
	end

	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") and not mounted[part] then
			weld(part, root)
		end
	end

	return { Model = model, Claw = claw, Stow = root.CFrame:ToObjectSpace(clawRoot.CFrame), Cables = rest }
end

local function muzzles(model: Model): { Attachment }
	local found: { Attachment } = {}

	for _, name in Config.Names.Muzzles do
		local muzzle = model:FindFirstChild(name, true)

		if muzzle and muzzle:IsA("Attachment") then
			table.insert(found, muzzle)
		end
	end

	return found
end

function Rig.Spawn(): Types.Rig?
	if not prototype then
		prototype = build()
	end

	local made = prototype
	local folder = find(workspace, Config.Folder)
	if not made or not folder then return nil end

	local model = made.Model:Clone()
	local claw = made.Claw:Clone()
	local root = model.PrimaryPart :: BasePart

	model.Parent = folder
	claw.Parent = folder

	return {
		Model = model,
		Root = root,
		Rotors = joints(model, "Rotor"),
		Doors = joints(model, "Door"),
		Table = joints(model, "Table")[1],
		Traverse = joints(model, "Traverse")[1],
		Elevation = joints(model, "Elevation")[1],
		Muzzles = muzzles(model),
		Claw = claw,
		ClawRoot = claw.PrimaryPart :: BasePart,
		Jaws = joints(claw, "Jaw"),
		Cables = if made.Cables then parts(model, Config.Names.Cables)[1] else nil,
		CableRest = made.Cables,
		Stow = made.Stow,
	}
end

function Rig.Remove(rig: Types.Rig)
	rig.Model:Destroy()
	rig.Claw:Destroy()
end

return Rig
