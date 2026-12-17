local CollectionService = game:GetService("CollectionService")

local Glass = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Glass")

local Break = require("./Break")
local Config = require("./Config")

local Bodies = {}

local checked: { [BasePart]: number } = {}

local function bodyOf(hit: BasePart): Model?
	local model = hit:FindFirstAncestorOfClass("Model")

	while model and not model:FindFirstChildOfClass("Humanoid") do
		model = model:FindFirstAncestorOfClass("Model")
	end

	return model
end

local function watch(service, pane: Instance)
	if not pane:IsA("BasePart") then return end

	pane.Touched:Connect(function(hit: BasePart)
		if Glass.Broken(pane) or not bodyOf(hit) then return end

		local velocity = hit.AssemblyLinearVelocity
		if velocity.Magnitude < Config.Body.Speed then return end

		local now = os.clock()
		if checked[pane] and now - checked[pane] < Config.Body.Cooldown then return end
		checked[pane] = now

		local frame = Glass.Pane(pane).Frame
		local at = frame:PointToObjectSpace(hit.Position)

		Break.Pane(service, pane, frame * Vector3.new(at.X, at.Y, 0), velocity)
	end)
end

function Bodies.Follow(service)
	local tag = Glass.Config.Tag

	CollectionService:GetInstanceAddedSignal(tag):Connect(function(pane: Instance)
		watch(service, pane)
	end)

	CollectionService:GetInstanceRemovedSignal(tag):Connect(function(pane: Instance)
		checked[pane :: BasePart] = nil
	end)

	for _, pane in CollectionService:GetTagged(tag) do
		watch(service, pane)
	end
end

return Bodies
