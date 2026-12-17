local Config = require("./Config")
local Types = require("./Types")

local Glow = {}

local strikes: { Types.Strike } = {}

local function shape(entry: Types.Strike): Types.Ripple
	return if entry.Style == "Breach" then Config.Breach else Config.Impact
end

function Glow.Add(position: Vector3, strength: number?, style: Types.Style?)
	table.insert(strikes, { Position = position, Born = os.clock(), Strength = strength or 1, Style = style or "Impact" })

	while #strikes > Config.Impact.Max do
		table.remove(strikes, 1)
	end
end

function Glow.Live(now: number): { Types.Strike }
	for index = #strikes, 1, -1 do
		local entry = strikes[index]

		if now - entry.Born > shape(entry).Life then
			table.remove(strikes, index)
		end
	end

	return strikes
end

function Glow.View(entry: Types.Strike): number
	return shape(entry).View
end

function Glow.Reach(entry: Types.Strike, now: number, spacing: number): number
	local ripple = shape(entry)
	local front = (now - entry.Born) * ripple.Speed / spacing

	return (math.min(math.max(front + ripple.Width + 1, ripple.Core + 1), ripple.Rings + 1) + 0.5) * spacing
end

function Glow.Impact(point: Vector3, now: number, spacing: number): (number, number, number)
	local edge, fill, heat = 0, 0, 0
	local edgeMost, fillMost = 0, 0

	for _, entry in strikes do
		local ripple = shape(entry)
		local age = now - entry.Born
		local fade = 1 - age / ripple.Life

		if fade > 0 then
			local ring = math.floor((point - entry.Position).Magnitude / spacing + 0.5)
			local outward = 1 - ring / (ripple.Rings + 1)

			if outward > 0 then
				local band = (ring - age * ripple.Speed / spacing) / ripple.Width
				local lit = math.exp(-band * band) * fade ^ ripple.Hold * outward ^ ripple.Taper

				if ring <= ripple.Core and age < ripple.FlashLife then
					local rise = if ripple.Swell > 0 then math.min(age / ripple.Swell, 1) else 1
					local core = 1 - ring / (ripple.Core + 1)
					lit += rise * (1 - age / ripple.FlashLife) * core
				end

				lit *= entry.Strength
				edge += lit * ripple.Edge
				fill += lit * ripple.Fill
				heat += lit
				edgeMost = math.max(edgeMost, ripple.Edge)
				fillMost = math.max(fillMost, ripple.Fill)
			end
		end
	end

	return math.min(edge, edgeMost), math.min(fill, fillMost), math.min(heat, 1)
end

function Glow.Idle(point: Vector3, now: number): number
	local idle = Config.Idle
	local phase = (point.Y - now * idle.Speed) / idle.Spacing
	local away = math.abs(phase - math.floor(phase + 0.5)) * idle.Spacing
	local reach = away / idle.Width
	local band = math.exp(-reach * reach)

	local scale = idle.Scale
	local shimmer = math.sin(now * idle.Drift + point.X * scale + point.Y * scale * 1.3)
		* math.sin(now * idle.Drift * 0.7 + point.Z * scale * 1.1)

	return math.clamp(band + idle.Shimmer * (shimmer * 0.5 + 0.5), 0, 1)
end

return Glow
