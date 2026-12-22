local CollectionService = game:GetService("CollectionService")

local CorpseLibrary = require("@game/ReplicatedStorage/Libraries/CharacterLibrary/CorpseLibrary")
local Carrier = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Carrier")

local Config = require("./Config")
local Types = require("./Types")

local Body = {}

local DROPPED = { "Script", "LocalScript", "Sound", "Constraint", "JointInstance", "ParticleEmitter", "Trail", "Beam", "BillboardGui" }

function Body.Find(id: number): Model?
	for _, corpse in CollectionService:GetTagged(CorpseLibrary.Tag) do
		if corpse:IsA("Model") and corpse.Parent and corpse:GetAttribute(CorpseLibrary.GrabbedAttribute) == id then
			return corpse
		end
	end

	return nil
end

local function hide(corpse: Model)
	for _, part in corpse:GetDescendants() do
		if part:IsA("BasePart") or part:IsA("Decal") then
			part.LocalTransparencyModifier = 1
		end
	end
end

local function clean(copy: Model)
	for _, descendant in copy:GetDescendants() do
		for _, class in DROPPED do
			if descendant:IsA(class) then
				descendant:Destroy()
				break
			end
		end
	end

	for _, descendant in copy:GetDescendants() do
		for _, tag in descendant:GetTags() do
			descendant:RemoveTag(tag)
		end

		if descendant:IsA("BasePart") then
			descendant.Anchored = true
			descendant.CanCollide = false
			descendant.CanQuery = false
			descendant.CanTouch = false
			descendant.LocalTransparencyModifier = 0
		elseif descendant:IsA("Humanoid") then
			descendant.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
			descendant.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
		end
	end

	for _, tag in copy:GetTags() do
		copy:RemoveTag(tag)
	end
end

function Body.Take(corpse: Model, folder: Instance, claw: CFrame): Types.Lifted?
	local archivable = corpse.Archivable
	corpse.Archivable = true

	local copy = corpse:Clone()
	corpse.Archivable = archivable

	if not copy then return nil end

	clean(copy)

	local torso = copy:FindFirstChild("Torso") or copy:FindFirstChild("HumanoidRootPart")

	if not torso or not torso:IsA("BasePart") then
		copy:Destroy()
		return nil
	end

	local shift = (claw * CFrame.new(0, -Config.Claw.Hold * Carrier.Config.Scale, 0)).Position - torso.Position
	local lifted: Types.Lifted = { Model = copy, Parts = {}, From = {}, Offset = {} }

	for _, part in copy:GetDescendants() do
		if part:IsA("BasePart") then
			table.insert(lifted.Parts, part)
			table.insert(lifted.From, part.CFrame)
			table.insert(lifted.Offset, claw:ToObjectSpace(part.CFrame + shift))
		end
	end

	hide(corpse)
	copy.Parent = folder

	return lifted
end

function Body.Place(lifted: Types.Lifted, claw: CFrame, grip: number)
	local frames = table.create(#lifted.Parts)

	for index in lifted.Parts do
		local final = claw * lifted.Offset[index]
		frames[index] = if grip >= 1 then final else lifted.From[index]:Lerp(final, grip)
	end

	workspace:BulkMoveTo(lifted.Parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
end

function Body.Remove(lifted: Types.Lifted)
	lifted.Model:Destroy()
end

return Body
