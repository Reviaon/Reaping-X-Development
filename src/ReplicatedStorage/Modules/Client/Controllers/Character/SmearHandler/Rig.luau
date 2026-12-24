local Config = require("./Config")
local Tint = require("./Tint")
local Types = require("./Types")

local Rig = {}

local function motorTo(part: BasePart, holder: Instance): Motor6D?
	for _, child in holder:GetChildren() do
		if child:IsA("Motor6D") and child.Part1 == part then return child end
	end

	return nil
end

local function piecesOn(character: Model, part: BasePart): ({ BasePart }, BasePart?)
	local container = character:FindFirstChild(Config.Clothing)
	local covers: { BasePart } = { part }
	local biggest: BasePart?, most = nil, 0
	if not container then return covers, nil end

	for _, weld in container:GetDescendants() do
		if not weld:IsA("WeldConstraint") and not weld:IsA("JointInstance") then continue end

		local joint = weld :: any
		local piece = if joint.Part0 == part then joint.Part1 else nil
		if not piece or not piece:IsA("BasePart") or piece.Transparency >= 1 then continue end

		local size = piece.Size
		local volume = size.X * size.Y * size.Z

		table.insert(covers, piece)

		if volume > most then
			biggest, most = piece, volume
		end
	end

	return covers, biggest
end

function Rig.Read(character: Model): Types.Rig?
	local root = character:FindFirstChild("HumanoidRootPart")
	local torso = character:FindFirstChild(Config.Torso)
	if not root or not root:IsA("BasePart") or not torso or not torso:IsA("BasePart") then return nil end

	local waist = motorTo(torso, root) or motorTo(torso, torso)
	if not waist then return nil end

	local limbs: { Types.Limb } = {}

	for _, name in Config.Limbs do
		local part = character:FindFirstChild(name)
		if not part or not part:IsA("BasePart") then return nil end

		local motor = motorTo(part, torso) or motorTo(part, part)
		if not motor then return nil end

		local covers, worn = piecesOn(character, part)

		table.insert(limbs, {
			Name = name,
			Part = part,
			Motor = motor,
			Half = part.Size / 2,
			Cells = Tint.Read(part, worn),
			Skin = part.Color,
			Worn = worn,
			Covers = covers,
			Hidden = {},
			Speed = 0,
			Swing = nil,
			Teeth = nil,
			Until = nil,
			Shown = false,
		})
	end

	return { Root = root, Waist = waist, Limbs = limbs }
end

function Rig.Dress(character: Model, rig: Types.Rig)
	for _, limb in rig.Limbs do
		limb.Covers, limb.Worn = piecesOn(character, limb.Part)
		limb.Cells = Tint.Read(limb.Part, limb.Worn)
		limb.Skin = limb.Part.Color
	end
end

function Rig.Seen(limb: Types.Limb): boolean
	local worn = limb.Worn
	local part = if worn and worn.Parent then worn else limb.Part

	return part.Transparency < 1 and part.LocalTransparencyModifier < Config.Hidden
end

function Rig.Whole(rig: Types.Rig): boolean
	for _, limb in rig.Limbs do
		if not limb.Part.Parent or not limb.Motor.Parent or not limb.Motor.Enabled then return false end
	end

	return rig.Root.Parent ~= nil
end

return Rig
