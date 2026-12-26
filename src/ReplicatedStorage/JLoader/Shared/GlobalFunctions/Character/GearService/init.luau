--[[@
	**GearService**: hangs gear (quivers, sheathed weapons) on a character's limbs
	- **Gear models** live under `ReplicatedStorage`, found by name (`Find`)
	  - `Centre` stands exactly where the limb goes (`Limb` attribute, the torso without one); every other part is worn at its offset from it
	  - A part's `Pivot` attachment is the point it sways around
	- **`Hang`** (server) joins a part to the limb, or to another hung part (`Host`)
	  - Without a `Sway` it's a fixed `Weld`
	  - With one it's a tagged `Motor6D` whose frame lines up with the limb, so the wearer's own client (`GearHandler`) can move it through `Transform`, which never replicates
	- **`Carried`** calls back whenever the tools a player has, held or stowed, change: every player's on the server (`Follow`), or one player's (`Track`)
]]
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Carried = require("@self/Carried")
local Config = require("@self/Config")
local Types = require("@self/Types")

local GearService = { Carried = Carried, Config = Config }

function GearService.Find(path: { string }, name: string): Model?
	local found: Instance? = ReplicatedStorage

	for _, segment in path do
		found = found and found:FindFirstChild(segment)
	end

	local model = found and found:FindFirstChild(name)

	return if model and model:IsA("Model") then model else nil
end

--@ The weapon a Tool is: what it is marked with, else its name
function GearService.Weapon(tool: Instance): string
	local marked = tool:GetAttribute(Config.Weapon)
	return if typeof(marked) == "string" then marked else tool.Name
end

function GearService.Centre(model: Model): BasePart?
	local centre = model:FindFirstChild(Config.Centre)
	return if centre and centre:IsA("BasePart") then centre else nil
end

function GearService.Limb(character: Model, model: Model): BasePart?
	local name = model:GetAttribute(Config.LimbAttribute)
	local limb = character:FindFirstChild(if typeof(name) == "string" then name else Config.DefaultLimb)

	return if limb and limb:IsA("BasePart") then limb else nil
end

function GearService.Pivot(source: BasePart, offset: CFrame): Vector3?
	local pivot = source:FindFirstChild(Config.Pivot)
	return if pivot and pivot:IsA("Attachment") then offset * pivot.Position else nil
end

function GearService.Hang(hang: Types.Hang)
	local piece = hang.Piece

	piece.Name = hang.Name
	piece.Anchored = false
	piece.CanCollide = false
	piece.CanQuery = false
	piece.CanTouch = false
	piece.Massless = true
	piece.CFrame = hang.Limb.CFrame * hang.Offset

	local host = hang.Host
	local frame = CFrame.new(hang.Pivot or hang.Offset.Position)
	local joint: JointInstance = if hang.Sway then Instance.new("Motor6D") else Instance.new("Weld")

	joint.Name = Config.Joint
	joint.Part0 = if host then host.Part else hang.Limb
	joint.Part1 = piece
	joint.C0 = if host then host.Offset:Inverse() * frame else frame
	joint.C1 = hang.Offset:Inverse() * frame

	if hang.Sway then
		joint:SetAttribute(Config.SwayAttribute, hang.Sway)
		CollectionService:AddTag(joint, Config.SwayTag)
	end

	joint.Parent = piece
	piece.Parent = hang.Container
end

return GearService
