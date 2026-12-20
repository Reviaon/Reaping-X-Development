local Config = require("./Config")
local Types = require("./Types")

local Stride = {}

local CORNERS = { Vector3.new(-0.5, -0.5, -0.5), Vector3.new(0.5, -0.5, -0.5), Vector3.new(-0.5, -0.5, 0.5), Vector3.new(0.5, -0.5, 0.5) }

function Stride.Foot(leg: BasePart): Types.Foot
	return { Leg = leg, Armed = false, Peak = 0, Settling = false, Lowest = math.huge, PlantedAt = -math.huge, ArmedAt = -math.huge }
end

function Stride.Tip(leg: BasePart): Vector3
	return (leg.CFrame * CFrame.new(0, -leg.Size.Y / 2, 0)).Position
end

function Stride.Bottom(leg: BasePart): number
	local lowest = math.huge

	for _, corner in CORNERS do
		lowest = math.min(lowest, (leg.CFrame * (corner * leg.Size)).Y)
	end

	return lowest
end

function Stride.Reset(foot: Types.Foot)
	foot.Armed = false
	foot.Settling = false
	foot.Lowest = math.huge
end

local function swinging(height: number, other: number, low: boolean): number?
	if height >= Config.Lift then return Config.Rise end
	if not low then return nil end

	local swing = Config.Swing
	return if height - other >= swing.Gap and height >= -swing.Sink then swing.Rise else nil
end

function Stride.Still(character: Model): boolean
	for _, name in Config.Still do
		if character:GetAttribute(name) ~= nil then return true end
	end

	return false
end

function Stride.Low(character: Model): boolean
	for _, name in Config.Swing.When do
		if character:GetAttribute(name) then return true end
	end

	return false
end

function Stride.Planted(foot: Types.Foot, height: number, other: number, body: number, now: number, low: boolean): boolean
	if foot.Settling then
		foot.Lowest = math.min(foot.Lowest, body)
		if height > other and height < Config.Lift then return false end
		foot.Settling = false
	end

	if not foot.Armed then
		foot.Lowest = math.min(foot.Lowest, body)

		local rise = swinging(height, other, low)

		if rise and body >= foot.Lowest + rise and now - foot.PlantedAt >= Config.Rest then
			foot.Armed = true
			foot.Peak = height
			foot.ArmedAt = now
		end

		return false
	end

	if now - foot.ArmedAt > Config.Stale then
		Stride.Reset(foot)
		return false
	end

	foot.Peak = math.max(foot.Peak, height)
	if height > (if low then math.min(Config.Contact, foot.Peak - Config.Swing.Drop) else Config.Contact) then return false end
	if body > foot.Lowest + Config.Land then return false end

	foot.Armed = false
	foot.Settling = true
	foot.Lowest = body
	foot.PlantedAt = now
	return true
end

return Stride
