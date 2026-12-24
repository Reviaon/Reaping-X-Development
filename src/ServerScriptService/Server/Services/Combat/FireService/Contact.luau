local Jloader = require("@game/ReplicatedStorage/JLoader")
local Fire = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Fire")

local Brush = require("./Brush")
local Burns = require("./Burns")
local Config = require("./Config")

local StatusService = Jloader.GlobalFunctions.StatusService

local Contact = {}

local since: { [Instance]: number } = {}
local fields: { (point: Vector3) -> boolean } = {}

local function near(root: BasePart, model: Model, sources: { Instance }): { Instance }
	local found = {}

	for _, source in sources do
		local reach = Config.Contact.Near + (if source:IsA("BasePart") and Fire.IsBrush(source) then source.Size.Magnitude / 2 else 0)

		if (Fire.Middle(source) - root.Position).Magnitude <= reach and not source:IsDescendantOf(model) then
			table.insert(found, source)
		end
	end

	return found
end

local function within(point: Vector3): boolean
	for _, field in fields do
		if field(point) then return true end
	end

	return false
end

local function touching(model: Model, sources: { Instance }, everywhere: boolean): ({ string }, Instance?)
	local names: { string }, heights: { [string]: number }, one: Instance? = {}, {}, nil

	for _, piece in Fire.Parts.All(model) do
		if everywhere then
			heights[piece.Name] = Fire.Parts.Frame(piece).Position.Y
			table.insert(names, piece.Name)
			continue
		end

		for _, source in sources do
			if Fire.Touches(source, piece) then
				heights[piece.Name] = Fire.Parts.Frame(piece).Position.Y
				table.insert(names, piece.Name)
				one = source
				break
			end
		end
	end

	table.sort(names, function(a, b)
		return heights[a] < heights[b]
	end)

	return names, one
end

local function look(model: Model, sources: { Instance }, now: number): boolean
	local root = model:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then return false end

	local close, everywhere = near(root, model, sources), within(root.Position)
	if (#close == 0 and not everywhere) or StatusService:IsHitImmune(model) then return false end

	local names, source = touching(model, close, everywhere)
	if #names == 0 then return false end

	since[model] = since[model] or now + Config.Contact.Catch

	local by = if source then Brush.By(source) else nil

	for _, name in names do
		local left = Burns.Left(model, name)

		if left > 0 then
			if left < Config.Burn.Seconds - Config.Contact.Again then
				Burns.Start(model, name, nil, by)
			end
		elseif now >= since[model] and Burns.Start(model, name, nil, by) then
			since[model] = now + Config.Contact.Each
		end
	end

	return true
end

function Contact.Field(field: (point: Vector3) -> boolean)
	table.insert(fields, field)
end

function Contact.Step(now: number)
	local world = workspace:FindFirstChild("World")
	local live = world and world:FindFirstChild("Live")
	local sources = Fire.Sources()
	local inside: { [Instance]: boolean } = {}

	if live and (#sources > 0 or #fields > 0) then
		for _, model in live:GetChildren() do
			if model:IsA("Model") and look(model, sources, now) then
				inside[model] = true
			end
		end
	end

	for model in since do
		if not inside[model] then
			since[model] = nil
		end
	end
end

return Contact
