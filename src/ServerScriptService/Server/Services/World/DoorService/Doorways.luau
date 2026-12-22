local Doors = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Doors")

local Config = require("./Config")
local Leaf = require("./Leaf")
local Registry = require("./Registry")
local Types = require("./Types")

local Doorways = {}

local function offer(leaf: Types.Leaf): Types.Doorway
	local settings = Config.Prompt
	local handle = leaf.Kind.Handle

	Doors.Rest(leaf.Model, leaf.Hinge, Vector3.new(0, handle.Up, -leaf.Width * handle.Along))

	local anchor = Instance.new("Part")
	anchor.Name = settings.Name
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	anchor.CastShadow = false
	anchor.Transparency = 1
	anchor.Size = Vector3.one * 0.2

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = settings.Open
	prompt.ObjectText = leaf.Kind.Label or settings.Label
	prompt.MaxActivationDistance = settings.Reach
	prompt.HoldDuration = settings.Hold
	prompt.RequiresLineOfSight = false
	prompt:AddTag(Doors.Config.Prompt)
	prompt.Parent = anchor

	local doorway: Types.Doorway = { Leaf = leaf, Anchor = anchor, Prompt = prompt, Open = false, Busy = false }

	Doorways.Place(doorway)
	anchor.Parent = leaf.Model

	return doorway
end

function Doorways.Place(doorway: Types.Doorway)
	local leaf = doorway.Leaf

	doorway.Anchor.CFrame = Doors.Turn(leaf.Hinge, leaf.Angle)
		* leaf.Hinge
		* CFrame.new(0, leaf.Kind.Handle.Up, -leaf.Width * Config.Prompt.Along)
end

function Doorways.Find(root: Instance): { Types.Doorway }
	local doorways: { Types.Doorway } = {}

	for _, model in root:GetDescendants() do
		if not model:IsA("Model") then continue end

		local kind = Registry.KindOf(model)
		local leaf = kind and Leaf.new(model, kind)

		if leaf then
			table.insert(doorways, offer(leaf))
		end
	end

	return doorways
end

return Doorways
