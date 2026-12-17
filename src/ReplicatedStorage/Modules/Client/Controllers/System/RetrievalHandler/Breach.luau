local Border = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Border")

local Config = require("./Config")
local Types = require("./Types")

local Breach = {}

local function gather(into: Types.Shades, model: Instance)
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") and item.Transparency < 1 then
			table.insert(into.Parts, item)
		elseif item:IsA("Decal") and item.Parent and item.Parent:IsA("BasePart") then
			table.insert(into.Decals, item)
		end
	end
end

local function fade(position: Vector3, centre: Vector3?, radius: number?): number
	if not centre or not radius then return 0 end

	local gap = radius - (position - centre).Magnitude
	return math.clamp(0.5 - gap / Config.Breach.Soft, 0, 1)
end

local function show(shades: Types.Shades, centre: Vector3?, radius: number?)
	for _, part in shades.Parts do
		part.LocalTransparencyModifier = fade(part.Position, centre, radius)
	end

	for _, decal in shades.Decals do
		local part = decal.Parent

		if part and part:IsA("BasePart") then
			decal.LocalTransparencyModifier = fade(part.Position, centre, radius)
		end
	end
end

function Breach.Make(rig: Types.Rig): Types.Veil
	local shades = { Parts = {}, Decals = {} }
	gather(shades, rig.Model)
	gather(shades, rig.Stretcher)

	local _, size = rig.Model:GetBoundingBox()

	return { Rig = shades, Body = nil, Span = size.Magnitude / 2 + Config.Breach.Soft, Near = nil, Clipped = true }
end

function Breach.Step(veil: Types.Veil, at: Vector3, now: number, lifted: Types.Lifted?)
	if lifted and not veil.Body then
		local shades = { Parts = {}, Decals = {} }
		gather(shades, lifted.Model)
		veil.Body = shades
	end

	local centre, radius = Border.At(now)
	local gap = if centre and radius then radius - (at - centre).Magnitude else math.huge

	if centre and radius then
		local offset = at - centre
		local near = math.abs(gap) < veil.Span * Config.Breach.Lead

		if near and veil.Near == false and offset.Magnitude > 1e-3 then
			Border.Pulse(centre + offset.Unit * radius, "Breach", Config.Breach.Strength)
		end

		veil.Near = near
	end

	local clipped = gap <= veil.Span
	if not clipped and not veil.Clipped then return end

	veil.Clipped = clipped

	local body = veil.Body
	local from, size = if clipped then centre else nil, if clipped then radius else nil

	show(veil.Rig, from, size)

	if body then
		show(body, from, size)
	end
end

return Breach
