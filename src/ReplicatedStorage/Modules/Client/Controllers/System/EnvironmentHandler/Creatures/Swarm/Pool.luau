local Types = require("../../Types")

local Pool = {}

function Pool.Take(flock: Types.Flock): BasePart
	local part = table.remove(flock.Cache)
	if part then return part end

	local made = flock.Template:Clone()
	made.Anchored = true
	made.CanCollide = false
	made.CanQuery = false
	made.CanTouch = false
	made.CastShadow = false
	made.Locked = true

	local record: Types.FlyRecord = { Lights = {}, Emitters = {}, Trails = {}, Transparency = made.Transparency }

	for _, item in made:GetDescendants() do
		if item:IsA("Light") then
			item.Range = 0
			table.insert(record.Lights, { Light = item, Brightness = item.Brightness })
		elseif item:IsA("ParticleEmitter") then
			item.Enabled = true
			table.insert(record.Emitters, { Emitter = item, Rate = item.Rate, Brightness = item.Brightness })
		elseif item:IsA("Trail") then
			table.insert(record.Trails, { Trail = item, Enabled = item.Enabled })
		end
	end

	flock.Records[made] = record
	made.Transparency = 1
	made.Parent = flock.Folder

	return made
end

function Pool.Fade(flock: Types.Flock, record: Types.FlyRecord, alpha: number, glow: number)
	local idle = math.clamp(flock.Def.EmitIdle, 0, 1)
	local share = idle + (1 - idle) * math.clamp(glow, 0, 1)

	for _, entry in record.Emitters do
		entry.Emitter.Rate = entry.Rate * alpha
		entry.Emitter.Brightness = entry.Brightness * share * alpha
	end

	for _, entry in record.Trails do
		entry.Trail.Enabled = entry.Enabled and alpha > 0.02
	end
end

function Pool.Release(flock: Types.Flock, part: BasePart)
	local record = flock.Records[part]

	if record then
		for _, entry in record.Lights do
			entry.Light.Range = 0
		end

		Pool.Fade(flock, record, 0, 0)
	end

	part.Transparency = 1
	table.insert(flock.Cache, part)
end

return Pool
