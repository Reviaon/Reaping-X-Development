local Config = require("../Config")

local Dodge = {}

function Dodge.Dodging(model: Instance?, at: number, lead: number?): boolean
	if not model then return false end

	local from = model:GetAttribute(Config.Dodge.From)
	local untilTime = model:GetAttribute(Config.Dodge.Until)

	if typeof(from) ~= "number" or typeof(untilTime) ~= "number" then return false end

	return at >= from + (lead or 0) and at <= untilTime
end

function Dodge.Of(instance: Instance): Model?
	local now = workspace:GetServerTimeNow()
	local current = instance.Parent

	while current and current ~= workspace do
		if current:IsA("Model") and Dodge.Dodging(current, now) then
			return current
		end

		current = current.Parent
	end

	return nil
end

return Dodge
