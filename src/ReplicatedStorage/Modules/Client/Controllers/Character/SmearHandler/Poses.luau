--!native
local Config = require("./Config")
local Types = require("./Types")

local Poses = {}

function Poses.Record(poses: { Types.Pose }, rig: Types.Rig, clock: number)
	local limbs = table.create(#rig.Limbs)

	for index, limb in rig.Limbs do
		limbs[index] = limb.Motor.Transform
	end

	table.insert(poses, 1, {
		Clock = clock,
		Root = rig.Root.CFrame,
		Waist = rig.Waist.Transform,
		Limbs = limbs,
	})

	while #poses > 2 and clock - poses[#poses].Clock > Config.History do
		table.remove(poses)
	end
end

function Poses.Oldest(poses: { Types.Pose }): number
	return if #poses > 0 then poses[1].Clock - poses[#poses].Clock else 0
end

local function around(poses: { Types.Pose }, ago: number): (Types.Pose, Types.Pose, number)
	local clock = poses[1].Clock - ago

	for index = 2, #poses do
		local older = poses[index]

		if older.Clock <= clock then
			local newer = poses[index - 1]
			return newer, older, (newer.Clock - clock) / math.max(newer.Clock - older.Clock, 1e-4)
		end
	end

	local last = poses[#poses]
	return last, last, 0
end

function Poses.At(poses: { Types.Pose }, rig: Types.Rig, index: number, ago: number, travel: boolean?): CFrame
	local newer, older, share = around(poses, ago)
	local waist = rig.Waist
	local torso = waist.C0 * newer.Waist:Lerp(older.Waist, share) * waist.C1:Inverse()
	local motor = rig.Limbs[index].Motor

	local body = if travel then poses[1].Root:Inverse() * newer.Root:Lerp(older.Root, share) else CFrame.identity

	return body * torso * motor.C0 * newer.Limbs[index]:Lerp(older.Limbs[index], share) * motor.C1:Inverse()
end

function Poses.Stroke(poses: { Types.Pose }, rig: Types.Rig, index: number, point: Vector3, most: number, travel: boolean?): number
	local last = Poses.At(poses, rig, index, 0) * point
	local way, length, ago = nil :: Vector3?, 0, 0

	for older = 2, #poses do
		local gone = poses[1].Clock - poses[older].Clock
		local at = Poses.At(poses, rig, index, gone, travel) * point
		local moved = last - at

		if moved.Magnitude < Config.Still * (gone - ago) or (way and moved:Dot(way) <= 0) then break end

		length += moved.Magnitude
		last, way, ago = at, moved, gone

		if length >= most then break end
	end

	return ago
end

return Poses
