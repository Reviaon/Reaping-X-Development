local Config = require("./Config")
local Poses = require("./Poses")
local Types = require("./Types")

local Swing = {}

function Swing.Step(poses: { Types.Pose }, rig: Types.Rig, index: number, move: Types.Move, delta: number)
	local limb = rig.Limbs[index]
	local clock = poses[1].Clock
	local look = math.min(Config.Look, Poses.Oldest(poses))
	if look <= 0 then return end

	local now = Poses.At(poses, rig, index, 0)
	local tip = Vector3.new(0, -limb.Half.Y, 0)
	local going = (now * tip - Poses.At(poses, rig, index, look) * tip) / look
	local speed = going.Magnitude
	local floor = move.Floor or Config.Floor
	local swing = limb.Swing

	limb.Speed = speed

	if speed < floor * Config.Settle then
		limb.Swing = nil
		return
	end

	if not swing then
		if speed < floor then return end
		swing = { From = clock, Peak = 0, Swept = 0, Way = Vector3.zAxis, Drawn = nil }
		limb.Swing = swing
	end

	local live = swing :: Types.Swing

	if live.Drawn and clock - live.Drawn > Config.Slash.Rest then
		live.From, live.Peak, live.Swept, live.Drawn = clock, 0, 0, nil
	end

	live.Way = now:VectorToObjectSpace(going).Unit
	live.Peak = math.max(live.Peak, speed)
	live.Swept += speed * delta
end

function Swing.Due(limb: Types.Limb, move: Types.Move): boolean
	local swing, settings = limb.Swing, Config.Slash
	if move.Calm or not swing or swing.Drawn or swing.Swept < settings.Least or swing.Peak < (move.Slash or settings.Speed) then return false end

	return limb.Speed <= swing.Peak * settings.Past or swing.Swept >= (move.Most or settings.Most)
end

function Swing.Joins(limb: Types.Limb, move: Types.Move): boolean
	local swing, settings = limb.Swing, Config.Slash
	local join = settings.Join

	return swing ~= nil
		and not swing.Drawn
		and swing.Swept >= settings.Least * join
		and swing.Peak >= (move.Slash or settings.Speed) * join
end

return Swing
