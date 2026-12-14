local GearService = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Character/GearService")

local Config = require("./Config")

local Wear = {}

function Wear.Worn(character: Model): Model?
	local worn = character:FindFirstChild(Config.Worn)
	return if worn and worn:IsA("Model") then worn else nil
end

function Wear.Remove(character: Model)
	local worn = Wear.Worn(character)

	if worn then
		worn:Destroy()
	end
end

function Wear.Put(character: Model, name: string): boolean
	local worn = Wear.Worn(character)
	if worn and worn:GetAttribute(Config.NameAttribute) == name then return true end

	Wear.Remove(character)

	local model = GearService.Find(Config.Backpacks, name)
	local centre = model and GearService.Centre(model)

	if not model or not centre then
		warn(`[BackpackService] No backpack "{name}" with a {GearService.Config.Centre} under ReplicatedStorage.{table.concat(Config.Backpacks, ".")}`)
		return false
	end

	local limb = GearService.Limb(character, model)
	if not limb then return false end

	local container = Instance.new("Model")
	container.Name = Config.Worn
	container:SetAttribute(Config.NameAttribute, name)

	for _, source in model:GetDescendants() do
		if not source:IsA("BasePart") or source == centre then continue end

		local offset = centre.CFrame:ToObjectSpace(source.CFrame)

		GearService.Hang({
			Piece = source:Clone(),
			Name = source.Name,
			Limb = limb,
			Offset = offset,
			Container = container,
		})
	end

	container.Parent = character

	return true
end

return Wear
