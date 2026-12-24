--[[@
	**Footing**: how the ground lies under a four-legged (or legless) body, and the lean that puts its feet on it
	- **`Read`** casts one ray at its front feet and one at its hind feet: `Pitch` nose up, `Roll` right side up (radians), `Lift` studs its feet are off the line between them. A foot that starts inside a steep hill is looked for again from above
	- **`Stand`** is where those feet are from its root: X half their spread, Y the front ones, Z the hind ones (both along its length, front negative)
	- **`Lean`** is the turn about the ground under the root that does it; **`Set`** gives it to the body and its chest collider, through their joints' `Transform`. A playing clip clears that every frame, so it is set again before each physics step
	- **Shared** by the server (`MobService/Body/Slope`, so hits land on what is seen) and every client (`MobPoseHandler/Slope`, drawn smoothly)
]]
local Footing = {}

export type Reading = {
	Pitch: number,
	Roll: number,
	Lift: number,
	Air: boolean,
}

Footing.Settings = {
	Attribute = "MobStand", --@ Model attribute holding its `Stand`
	Height = "MobRootHeight", --@ Model attribute: studs from the ground to its root, standing
	Joint = "MobRootJoint", --@ Motor6D from its root to everything seen
	Chest = "MobChestJoint", --@ Motor6D from its root to its chest collider, on long bodies
}

local MOST = { Pitch = math.rad(42), Roll = math.rad(18) }
local ROLL = 0.65
local LEDGE = 1.15
local AIR = { Least = 1, Span = 0.2 }
local SINK = 0.6
local DIP = 0.4
local WALKABLE = 0.55

local LEVEL: Reading = { Pitch = 0, Roll = 0, Lift = 0, Air = false }
local FLYING: Reading = { Pitch = 0, Roll = 0, Lift = 0, Air = true }

Footing.Level = LEVEL

local function slopeOf(normal: Vector3, along: Vector3): number
	return if normal.Y > 1e-3 then -normal:Dot(along) / normal.Y else 0
end

local function under(foot: Vector3, floor: number, height: number, reach: number, params: RaycastParams): RaycastResult?
	local hit = workspace:Raycast(foot + Vector3.yAxis * height, Vector3.yAxis * -(height * 2 + reach), params)
	if reach <= height or hit and hit.Position.Y > floor - DIP then return hit end

	local above = workspace:Raycast(foot + Vector3.yAxis * reach, Vector3.yAxis * -(reach - height), params)

	return if above and above.Normal.Y > WALKABLE then above else hit
end

function Footing.Read(frame: CFrame, height: number, stand: Vector3, params: RaycastParams): Reading
	local look = Vector3.new(frame.LookVector.X, 0, frame.LookVector.Z)
	local span = stand.Z - stand.Y
	if look.Magnitude < 1e-3 or span <= 0 then return LEVEL end

	look = look.Unit

	local floor = frame.Position.Y - height
	local front = under(frame.Position - look * stand.Y, floor, height, span * LEDGE, params)
	local back = under(frame.Position - look * stand.Z, floor, height, span * LEDGE, params)

	if front and back and math.abs(front.Position.Y - back.Position.Y) > span * LEDGE then
		if math.abs(front.Position.Y - floor) > math.abs(back.Position.Y - floor) then
			front = nil
		else
			back = nil
		end
	end

	local first, second = front or back, back or front
	if not first or not second then return FLYING end

	local frontY, backY = first.Position.Y, second.Position.Y
	local line = backY + (frontY - backY) * stand.Z / span
	local lift = line - floor
	if lift < -(height * SINK + AIR.Least + span * AIR.Span) then return FLYING end

	local right = look:Cross(Vector3.yAxis)
	local side = (slopeOf(first.Normal, right) + slopeOf(second.Normal, right)) / 2

	return {
		Pitch = math.clamp(math.atan2(frontY - backY, span), -MOST.Pitch, MOST.Pitch),
		Roll = math.clamp(math.atan(side) * ROLL, -MOST.Roll, MOST.Roll),
		Lift = math.clamp(lift, -height * SINK, height * SINK),
		Air = false,
	}
end

function Footing.Lean(height: number, pitch: number, roll: number, lift: number): CFrame
	return CFrame.new(0, lift - height, 0) * CFrame.Angles(pitch, 0, roll) * CFrame.new(0, height, 0)
end

function Footing.Set(joints: { Motor6D }, lean: CFrame)
	for _, joint in joints do
		joint.Transform = joint.C0:Inverse() * lean * joint.C0
	end
end

function Footing.Joints(root: Instance): { Motor6D }
	local joints = {}

	for _, name in { Footing.Settings.Joint, Footing.Settings.Chest } do
		local joint = root:FindFirstChild(name)

		if joint and joint:IsA("Motor6D") then
			table.insert(joints, joint)
		end
	end

	return joints
end

return Footing
