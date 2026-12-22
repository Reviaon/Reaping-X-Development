local Jloader = require("@game/ReplicatedStorage/JLoader")
local Fire = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Fire")

local Burns = require("./Burns")
local Config = require("./Config")

local StatusService = Jloader.GlobalFunctions.StatusService

local Contact = {}

local since: { [Instance]: number } = {}

local function near(root: BasePart, sources: { Instance }): { Instance }
	local found = {}

	for _, source in sources do
		if (Fire.Middle(source) - root.Position).Magnitude <= Config.Contact.Near then
			table.insert(found, source)
		end
	end

	return found
end

local function touching(model: Model, sources: { Instance }): { string }
	local names = {}

	for _, piece in Fire.Parts.All(model) do
		for _, source in sources do
			if Fire.Touches(source, piece) then
				table.insert(names, piece.Name)
				break
			end
		end
	end

	return names
end

local function look(model: Model, sources: { Instance }, now: number): boolean
	local root = model:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then return false end

	local close = near(root, sources)
	if #close == 0 or StatusService:IsHitImmune(model) then return false end

	local names = touching(model, close)
	if #names == 0 then return false end

	since[model] = since[model] or now
	if now - since[model] < Config.Contact.Catch then return true end

	for _, name in names do
		if Burns.Left(model, name) < Config.Burn.Seconds - Config.Contact.Again then
			Burns.Start(model, name)
		end
	end

	return true
end

function Contact.Step(now: number)
	local world = workspace:FindFirstChild("World")
	local live = world and world:FindFirstChild("Live")
	local sources = Fire.Sources()
	local inside: { [Instance]: boolean } = {}

	if live and #sources > 0 then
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
