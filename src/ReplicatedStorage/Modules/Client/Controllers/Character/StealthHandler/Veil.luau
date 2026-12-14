local Config = require("./Config")
local Types = require("./Types")

local Veil = {}

local veiled: { [Model]: Types.Veiled } = {}

local function fades(instance: Instance): boolean
	return instance:IsA("BasePart") or instance:IsA("Decal")
end

local function switches(instance: Instance): boolean
	for _, class in Config.Toggles do
		if instance:IsA(class) then return true end
	end

	return false
end

local function combined(wanted: number, amount: number): number
	return 1 - (1 - wanted) * (1 - amount)
end

local function restore(entry: Types.Veiled, instance: Instance)
	local faded = entry.Parts[instance]

	if faded then
		(instance :: any).LocalTransparencyModifier = faded.Wanted
		entry.Parts[instance] = nil
	end

	local switched = entry.Toggles[instance]

	if switched then
		(instance :: any).Enabled = switched.Wanted
		entry.Toggles[instance] = nil
	end
end

local function track(entry: Types.Veiled, instance: Instance)
	if fades(instance) then
		entry.Parts[instance] = { Wanted = (instance :: any).LocalTransparencyModifier, Set = -1 }
	elseif entry.Hide and switches(instance) then
		entry.Toggles[instance] = { Wanted = (instance :: any).Enabled }
	end
end

local function hold(entry: Types.Veiled)
	for instance, faded in entry.Parts do
		local current = (instance :: any).LocalTransparencyModifier :: number

		if faded.Set >= 0 and math.abs(current - faded.Set) > 1e-4 then
			faded.Wanted = current
		end

		local peak = entry.Peak
		local strength, held = peak, false

		if type(peak) == "function" then
			strength, held = peak(instance)
		end

		local target = combined(faded.Wanted, if held then strength else strength * entry.Amount)

		if math.abs(current - target) > 1e-4 then
			(instance :: any).LocalTransparencyModifier = target
		end

		faded.Set = target
	end

	for instance, switched in entry.Toggles do
		if (instance :: any).Enabled then
			switched.Wanted = true;
			(instance :: any).Enabled = false
		end
	end
end

function Veil.Apply(model: Model, peak: Types.Peak, hide: boolean)
	local entry = veiled[model]

	if entry then
		entry.Peak = peak
		entry.Target = 1
		return
	end

	local made: Types.Veiled = {
		Model = model,
		Peak = peak,
		Amount = 0,
		Target = 1,
		Hide = hide,
		Parts = {},
		Toggles = {},
		Connections = {},
	}

	for _, descendant in model:GetDescendants() do
		track(made, descendant)
	end

	table.insert(made.Connections, model.DescendantAdded:Connect(function(descendant)
		track(made, descendant)
	end))
	table.insert(made.Connections, model.DescendantRemoving:Connect(function(descendant)
		restore(made, descendant)
	end))

	veiled[model] = made
end

function Veil.Release(model: Model)
	local entry = veiled[model]

	if entry then
		entry.Target = 0
	end
end

local function lift(entry: Types.Veiled)
	for _, connection in entry.Connections do
		connection:Disconnect()
	end

	for instance in entry.Parts do
		restore(entry, instance)
	end

	for instance in entry.Toggles do
		restore(entry, instance)
	end

	veiled[entry.Model] = nil
end

function Veil.Step(deltaTime: number)
	local rate = if Config.Fade > 0 then deltaTime / Config.Fade else math.huge

	for model, entry in veiled do
		if not model.Parent then
			lift(entry)
			continue
		end

		local gap = entry.Target - entry.Amount
		entry.Amount += math.clamp(gap, -rate, rate)

		if entry.Target <= 0 and entry.Amount <= 0 then
			lift(entry)
		else
			hold(entry)
		end
	end
end

function Veil.Amount(model: Model): number
	local entry = veiled[model]
	return if entry then entry.Amount else 0
end

return Veil
