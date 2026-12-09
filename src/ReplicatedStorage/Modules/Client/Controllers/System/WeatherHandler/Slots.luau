local Types = require("./Types")

local Slots = {}

function Slots.Upright(position: Vector3, up: Vector3): CFrame
	local side = if math.abs(up.Y) < 0.99 then Vector3.yAxis else Vector3.xAxis

	return CFrame.fromMatrix(position, up:Cross(side).Unit, up)
end

function Slots.Templates(folder: Instance?): { ParticleEmitter }
	local list: { ParticleEmitter } = {}

	for _, source in if folder then folder:GetChildren() else {} do
		if source:IsA("ParticleEmitter") then
			table.insert(list, source)
		end
	end

	return list
end

function Slots.Share(total: number, share: number): number
	return math.ceil(total * share) + 1
end

function Slots.Build(parent: BasePart, template: ParticleEmitter, count: number, fixed: boolean): Types.Pool
	local pool: Types.Pool = { Points = {}, Emitters = {}, Used = 0 }

	for slot = 1, count do
		local point = Instance.new("Attachment")
		local emitter = template:Clone()
		emitter.Enabled = false

		if fixed then
			emitter.Lifetime = NumberRange.new(template.Lifetime.Min)
			emitter.Speed = NumberRange.new(template.Speed.Min)
		end

		emitter.Parent = point
		point.Name = `{template.Name}_{slot}`
		point.Parent = parent
		pool.Points[slot] = point
		pool.Emitters[slot] = emitter
	end

	return pool
end

function Slots.Free(pool: Types.Pool): boolean
	return pool.Used < #pool.Points
end

function Slots.Take(pool: Types.Pool): number?
	if pool.Used >= #pool.Points then return nil end

	pool.Used += 1

	return pool.Used
end

function Slots.Reset(pool: Types.Pool)
	pool.Used = 0
end

return Slots
