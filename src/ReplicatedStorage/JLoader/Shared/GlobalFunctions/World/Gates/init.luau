--[[@
	**Gates**: parts or models in an arena's map that open when a match starts (the City's cage doors), read the same way by the server and every client
	- **The plan** is written to attributes on the gate itself (`GateService`, server) as server times; every client works out where it is from `GetServerTimeNow`, so the rise is smooth and the same on every screen with nothing ticking over the network
	- **Pose** gives the gate's pivot and how far it has faded at any time: eased up by `Rise`, fading out over the last `Fade` share of the rise
]]
local Config = require("@self/Config")
local Types = require("@self/Types")

local Gates = { Config = Config }

export type Plan = Types.Plan
export type Settings = Types.Settings

local function smooth(value: number): number
	local x = math.clamp(value, 0, 1)
	return x * x * (3 - 2 * x)
end

function Gates.Parts(target: Instance): { BasePart }
	local parts: { BasePart } = {}

	if target:IsA("BasePart") then
		table.insert(parts, target)
	end

	for _, part in target:GetDescendants() do
		if part:IsA("BasePart") then
			table.insert(parts, part)
		end
	end

	return parts
end

function Gates.Write(target: PVInstance, from: CFrame, start: number, settings: Settings)
	local names = Config.Attributes

	target:SetAttribute(names.From, from)
	target:SetAttribute(names.Rise, settings.Rise)
	target:SetAttribute(names.Seconds, settings.Seconds)
	target:SetAttribute(names.Fade, settings.Fade)
	target:SetAttribute(names.Start, start)
	target:AddTag(Config.Tag)
end

function Gates.Read(target: Instance): Plan?
	local names = Config.Attributes
	local from, start = target:GetAttribute(names.From), target:GetAttribute(names.Start)
	local rise, seconds, fade = target:GetAttribute(names.Rise), target:GetAttribute(names.Seconds), target:GetAttribute(names.Fade)

	if typeof(from) ~= "CFrame" or typeof(start) ~= "number" then return nil end
	if typeof(rise) ~= "number" or typeof(seconds) ~= "number" or typeof(fade) ~= "number" then return nil end

	return { From = from, Start = start, Rise = rise, Seconds = seconds, Fade = fade }
end

function Gates.Progress(plan: Plan, now: number): number
	if plan.Seconds <= 0 then return if now >= plan.Start then 1 else 0 end

	return math.clamp((now - plan.Start) / plan.Seconds, 0, 1)
end

function Gates.Pose(plan: Plan, now: number): (CFrame, number)
	local progress = Gates.Progress(plan, now)
	local fade = if plan.Fade > 0 then math.clamp((progress - (1 - plan.Fade)) / plan.Fade, 0, 1) else (if progress >= 1 then 1 else 0)

	return plan.From + Vector3.yAxis * plan.Rise * smooth(progress), fade
end

return Gates
