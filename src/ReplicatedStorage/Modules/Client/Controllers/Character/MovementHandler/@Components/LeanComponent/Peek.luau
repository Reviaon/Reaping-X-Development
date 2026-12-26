--[[@
	**Peek**: the upper body leaning out to one side round its cover while aiming (`ProjectileAttackComponent/Aiming/Peek` says how far)
	- **The torso** tips over at the waist, and takes the arms, bow and head with it
	- **The legs stay as their clip has them:** the hip joints undo the torso's tilt
]]
local Config = require("./Config")
local Types = require("./Types")

type Body = Types.Body

local Peek = {}

function Peek.Hips(torso: Instance?): { Types.Hip }
	local hips: { Types.Hip } = {}

	for _, name in Config.Peek.Hips do
		local joint = torso and torso:FindFirstChild(name)

		if joint and joint:IsA("Motor6D") then
			table.insert(hips, { Joint = joint, Rest = joint.C0 })
		end
	end

	return hips
end

function Peek.Clear(body: Body)
	if body.Peek == 0 then return end

	body.Peek = 0

	for _, hip in body.Hips do
		hip.Joint.C0 = hip.Rest
	end
end

--@ Leans the pose the root joint's `frame` puts the torso in, and returns the C0 that does it
function Peek.Pose(body: Body, frame: CFrame, share: number): CFrame
	if share == 0 then
		Peek.Clear(body)
		return frame
	end

	body.Peek = share

	local look = Config.Peek
	local joint = body.Joint
	local torso = frame * joint.Transform * joint.C1:Inverse()
	local pivot = torso * look.Pivot
	local move = CFrame.new(pivot - Vector3.yAxis * look.Sink * math.abs(share))
		* CFrame.Angles(0, 0, -look.Tilt * share)
		* CFrame.new(-pivot)
	local back = (move * torso):Inverse() * torso

	for _, hip in body.Hips do
		hip.Joint.C0 = back * hip.Rest
	end

	return move * frame
end

return Peek
