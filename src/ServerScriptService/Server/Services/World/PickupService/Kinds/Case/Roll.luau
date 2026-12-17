local PickupRules = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/PickupRules")
local PickupTypes = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/PickupRules/Types")

local Registry = require("../../Registry")
local Types = require("../../Types")

export type Choice = {
	Kind: string,
	Item: string,
	Details: Types.Details,
}

type Candidate = {
	Kind: string,
	Item: string,
	Weight: number,
	Content: PickupTypes.Content,
}

local Roll = {}

local random = Random.new()

local function candidates(case: PickupTypes.Case): { Candidate }
	local pool: { Candidate } = {}

	for _, content in case.Contents do
		local maker = Registry.Find(content.Kind)

		if not maker then
			warn(`[PickupService] A case holds kind "{content.Kind}", which isn't in PickupService.Kinds`)
			continue
		end

		local items = if content.Item then { content.Item } else maker.Items()
		local share = (content.Weight or 1) / math.max(#items, 1)

		for _, item in items do
			table.insert(pool, { Kind = content.Kind, Item = item, Weight = share, Content = content })
		end
	end

	return pool
end

local function pick(weights: { [any]: number }): any
	local total = 0

	for _, weight in weights do
		total += weight
	end

	local roll = random:NextNumber(0, total)

	for value, weight in weights do
		roll -= weight
		if roll <= 0 then return value end
	end

	return next(weights)
end

local function details(content: PickupTypes.Content): Types.Details
	local made: Types.Details = table.clone(content.Details or {})
	local rolls: { [string]: { [any]: number } } = content.Roll or {}

	for name, weights in rolls do
		made[name] = pick(weights)
	end

	return made
end

local function allowed(player: Player, kind: string, item: string, rolled: Types.Details): boolean
	local probe = Instance.new("Configuration")
	probe:SetAttribute(PickupRules.Config.Attributes.Kind, kind)
	probe:SetAttribute(PickupRules.Config.Attributes.Item, item)

	for name, value in rolled do
		probe:SetAttribute(name, value)
	end

	local ok = PickupRules.Allowed(player, probe)
	probe:Destroy()

	return ok
end

function Roll.Pick(player: Player, case: PickupTypes.Case): Choice?
	local pool = candidates(case)

	while #pool > 0 do
		local weights: { [number]: number } = {}

		for index, candidate in pool do
			weights[index] = candidate.Weight
		end

		local chosen = table.remove(pool, pick(weights)) :: Candidate
		local rolled = details(chosen.Content)

		if allowed(player, chosen.Kind, chosen.Item, rolled) then
			return { Kind = chosen.Kind, Item = chosen.Item, Details = rolled }
		end
	end

	return nil
end

function Roll.Fixed(player: Player, case: PickupTypes.Case, kind: string, item: string, given: Types.Details): Choice?
	local made: Types.Details = table.clone(given)

	for _, content in case.Contents do
		if content.Kind ~= kind or (content.Item ~= nil and content.Item ~= item) then continue end

		for name, value in details(content) do
			if made[name] == nil then
				made[name] = value
			end
		end

		break
	end

	if not allowed(player, kind, item, made) then return nil end

	return { Kind = kind, Item = item, Details = made }
end

return Roll
