local AmmoService = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Combat/AmmoService")
local GearService = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Character/GearService")
local GearTypes = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Character/GearService/Types")

local Config = require("./Config")

local Wear = {}

local NAME_ATTRIBUTE = "Quiver"

local function slotNumber(part: BasePart): number?
	local parent = part.Parent
	if not parent or parent.Name ~= Config.Arrows then return nil end

	local digits = string.match(part.Name, `^{Config.ArrowName}(%d+)$`)

	return if digits then tonumber(digits) else nil
end

function Wear.Worn(character: Model): Model?
	local worn = character:FindFirstChild(AmmoService.Config.Worn)
	return if worn and worn:IsA("Model") then worn else nil
end

function Wear.Capacity(name: string): number?
	local model = GearService.Find(Config.Quivers, name)
	local arrows = model and model:FindFirstChild(Config.Arrows)

	return if arrows then #arrows:GetChildren() else nil
end

function Wear.Remove(character: Model)
	local worn = Wear.Worn(character)

	if worn then
		worn:Destroy()
	end
end

function Wear.Put(character: Model, name: string): boolean
	local worn = Wear.Worn(character)
	if worn and worn:GetAttribute(NAME_ATTRIBUTE) == name then return true end

	Wear.Remove(character)

	local model = GearService.Find(Config.Quivers, name)
	local centre = model and GearService.Centre(model)

	if not model or not centre then
		warn(`[QuiverService] No quiver "{name}" with a {GearService.Config.Centre} under ReplicatedStorage.{table.concat(Config.Quivers, ".")}`)
		return false
	end

	local limb = GearService.Limb(character, model)
	if not limb then return false end

	local container = Instance.new("Model")
	container.Name = AmmoService.Config.Worn
	container:SetAttribute(NAME_ATTRIBUTE, name)

	local function hang(source: BasePart, sway: string?, host: GearTypes.Host?): GearTypes.Host
		local slot = slotNumber(source)
		local offset = centre.CFrame:ToObjectSpace(source.CFrame)
		local piece = source:Clone()

		GearService.Hang({
			Piece = piece,
			Name = if slot then AmmoService.Config.Slot .. slot else NAME_ATTRIBUTE .. source.Name,
			Limb = limb,
			Offset = offset,
			Container = container,
			Host = host,
			Pivot = GearService.Pivot(source, offset),
			Sway = sway,
		})

		return { Part = piece, Offset = offset }
	end

	local bag = model:FindFirstChild(Config.Bag)
	local host = if bag and bag:IsA("BasePart") then hang(bag, Config.Sway.Bag) else nil

	for _, source in model:GetDescendants() do
		if not source:IsA("BasePart") or source == centre or source == bag then continue end

		if slotNumber(source) then
			hang(source, Config.Sway.Arrow, host)
		else
			hang(source)
		end
	end

	container.Parent = character

	return true
end

function Wear.Fill(character: Model, count: number, capacity: number)
	for index = 1, capacity do
		local arrow = AmmoService.Slot(character, index)

		if arrow then
			arrow.Transparency = if index <= count then 0 else 1
		end
	end
end

return Wear
