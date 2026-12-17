local Gates = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Gates")

local Types = require("../Types")

local Gate = {}

local openings: { [Instance]: number } = {}

local function settings(context: Types.Context): Gates.Settings?
	local given = context.Feature.Settings or {}
	local rise, seconds, fade = given.Rise, given.Seconds, given.Fade

	if typeof(rise) ~= "number" or typeof(seconds) ~= "number" then
		warn(`[FeatureService] {context.Arena}.{context.Name}: a Gate needs Settings.Rise and Settings.Seconds`)
		return nil
	end

	return { Rise = rise, Seconds = seconds, Fade = if typeof(fade) == "number" then fade else 0 }
end

local function shut(target: PVInstance)
	local from = target:GetAttribute(Gates.Config.Attributes.From)

	if typeof(from) == "CFrame" then
		target:PivotTo(from)
	end

	for _, part in Gates.Parts(target) do
		local names = Gates.Config.Attributes
		local shown, solid = part:GetAttribute(names.Shown), part:GetAttribute(names.Solid)

		if typeof(shown) == "number" then
			part.Transparency = shown
		else
			part:SetAttribute(names.Shown, part.Transparency)
		end

		if typeof(solid) == "boolean" then
			part.CanCollide = solid
		else
			part:SetAttribute(names.Solid, part.CanCollide)
		end
	end
end

local function open(target: PVInstance, plan: Gates.Settings, from: CFrame)
	target:PivotTo(from + Vector3.yAxis * plan.Rise)

	for _, part in Gates.Parts(target) do
		part.Transparency = 1
		part.CanCollide = false
	end
end

function Gate.Run(context: Types.Context)
	local target = context.Target
	if not target:IsA("PVInstance") then return end

	local plan = settings(context)
	if not plan then return end

	shut(target)

	local from = target:GetAttribute(Gates.Config.Attributes.From)
	local shutAt = if typeof(from) == "CFrame" then from else target:GetPivot()
	local start = workspace:GetServerTimeNow()
	local mine = (openings[target] or 0) + 1

	openings[target] = mine
	Gates.Write(target, shutAt, start, plan)

	task.delay(plan.Seconds, function()
		if openings[target] == mine and target.Parent then
			open(target, plan, shutAt)
		end
	end)
end

return Gate
