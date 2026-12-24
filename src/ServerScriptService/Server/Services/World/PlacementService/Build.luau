local PlacementRules = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/PlacementRules")

local Fire = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Fire")

local Config = require("./Config")

local Build = {}

function Build.Folder(): Instance
	local at: Instance = workspace

	for _, segment in PlacementRules.Config.Folder do
		local child = at:FindFirstChild(segment)

		if not child then
			child = Instance.new("Folder")
			child.Name = segment
			child.Parent = at
		end

		at = child
	end

	return at
end

function Build.Put(name: string, pivot: CFrame, owner: Player?): Model?
	local template = PlacementRules.Template(name)
	if not template then return nil end

	local model = template:Clone()

	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.Anchored = true
		end
	end

	local spec = PlacementRules.Spec(name)

	if spec and spec.Fuel then
		Fire.Stock(model, spec.Fuel)
	end

	if spec and spec.Signal then
		Fire.Mark(model, spec.Signal)
	end

	model.ModelStreamingMode = if spec and spec.Signal then Enum.ModelStreamingMode.Persistent else Enum.ModelStreamingMode.Atomic
	model:PivotTo(pivot)
	model:SetAttribute(PlacementRules.Config.Attribute, name)
	model:SetAttribute(PlacementRules.Config.PlacedAt, workspace:GetServerTimeNow())

	if owner then
		model:SetAttribute(Config.Owner, owner.UserId)
	end

	model.Parent = Build.Folder()

	return model
end

return Build
