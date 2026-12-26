--[[@
	**climb-catch**: makes the clips of a body catching a ledge out of a fall. Run it in the command bar in Edit
	- **`ClimbReach`:** the hands go out for the edge on the way down to it
	- **`ClimbCatch`:** both hands hold. The arms are yanked straight, the feet hit the wall, one slips and finds it again
	- **`ClimbCatchLeft` / `ClimbCatchRight`:** the fall tears the other hand off. The body swings open on the arm that held, comes back into the wall and gets its grip back
	- **Keyed as where things are,** in studs from the root as it hangs: the turn of the torso, the stretch of the arm that holds, and where hands and feet go. The joints are worked out from those, so a hand on the ledge stays on it
	- **Ends on `CatHang`,** exactly, so the hang's loop takes over without a seam
	- It leaves the clips in `ServerStorage.Animations.ClimbCatch`, and with `PREVIEW` a row of bodies in Workspace, one for each time in `SHOWN`
]]
local PREVIEW = false
local SHOWN = { 0, 0.08, 0.15, 0.24, 0.36, 0.52, 0.66, 0.78, 0.86, 0.94, 1.08, 1.3 }
local RATE = 30
local BLEND = 0.25 --@ Seconds at the end over which it becomes the hang

local V = Vector3.new
local LIP = 3.02
local HELD = { Left = V(-0.5, LIP, 0), Right = V(0.5, LIP, 0) }

--@ At: seconds. Turn: degrees the torso pitches back, yaws left and rolls left. Mid: studs across and out from the wall. Arm: from the holding shoulder to the ledge
--@ LH RH LF RF: hands and feet. Head: degrees up and left of the torso
local BOTH = {
	{ At = 0, Turn = V(-14, 0, 0), Mid = V(0, 0, 0.3), Arm = 1.5, LH = V(-0.65, 1.15, -1.35), RH = V(0.65, 1.15, -1.35), LF = V(-0.6, -2.4, 1), RF = V(0.6, -2.2, 1.3), Head = V(20, 0, 0), Reaching = true },
	{ At = 0.08, Turn = V(2, 0, 0), Mid = V(0, 0, 0.5), Arm = 2.3, LH = HELD.Left, RH = HELD.Right, LF = V(-0.6, -2.9, 0.7), RF = V(0.65, -2.8, 0.9), Head = V(20, 0, 0) },
	{ At = 0.16, Turn = V(14, 0, 0), Mid = V(0, 0, 0.55), Arm = 2.7, LH = HELD.Left, RH = HELD.Right, LF = V(-0.65, -3, -0.1), RF = V(0.7, -3, 0.1), Head = V(-22, 0, 0) },
	{ At = 0.24, Turn = V(20, 0, 0), Mid = V(0, 0, 0.8), Arm = 2.68, LH = HELD.Left, RH = HELD.Right, LF = V(-0.75, -2.5, -0.45), RF = V(0.75, -2.65, -0.45), Head = V(-26, 0, 0) },
	{ At = 0.38, Turn = V(12, 5, 2), Mid = V(-0.05, 0, 0.6), Arm = 2.52, LH = HELD.Left, RH = HELD.Right, LF = V(-0.7, -2.2, -0.45), RF = V(0.6, -3, -0.2), Head = V(-10, 0, 0) },
	{ At = 0.52, Turn = V(12, 3, 3), Mid = V(-0.05, 0, 0.62), Arm = 2.62, LH = HELD.Left, RH = HELD.Right, LF = V(-0.7, -2.1, -0.5), RF = V(0.6, -2.9, 0.15), Head = V(-14, -6, 0) },
	{ At = 0.68, Turn = V(9, 0, 0), Mid = V(0, 0, 0.55), Arm = 2.5, LH = HELD.Left, RH = HELD.Right, LF = V(-0.6, -1.95, -0.6), RF = V(0.6, -2.1, -0.55), Head = V(10, 0, 0) },
	{ At = 0.9, Turn = V(8, 0, 0), Mid = V(0, 0, 0.53), Arm = 2.45, LH = HELD.Left, RH = HELD.Right, LF = V(-0.55, -1.85, -0.65), RF = V(0.55, -1.85, -0.65), Head = V(30, 0, 0) },
}

--@ The left hand holds; the other clip is its mirror
local TORN = {
	BOTH[1],
	BOTH[2],
	{ At = 0.15, Turn = V(12, -6, -4), Mid = V(-0.05, 0, 0.55), Arm = 2.65, LH = HELD.Left, RH = V(0.55, LIP, 0.05), LF = V(-0.65, -3, 0), RF = V(0.7, -3.1, 0.3), Head = V(-20, 0, 0) },
	{ At = 0.24, Turn = V(12, -26, -13), Mid = V(-0.1, 0, 0.75), Arm = 2.6, LH = HELD.Left, RH = V(1.35, 2.2, 0.8), LF = V(-0.5, -3.1, 0.35), RF = V(0.9, -3.1, 0.9), Head = V(-8, 14, 0) },
	{ At = 0.38, Turn = V(12, -52, -20), Mid = V(-0.05, 0, 1), Arm = 2.45, LH = HELD.Left, RH = V(1.9, 0.1, 2.1), LF = V(-0.1, -2.9, 0.9), RF = V(0.7, -2.6, 1.9), Head = V(6, 34, 0) },
	{ At = 0.54, Turn = V(10, -62, -21), Mid = V(-0.05, 0, 1.05), Arm = 2.4, LH = HELD.Left, RH = V(1.3, -0.9, 2.2), LF = V(-0.1, -2.7, 0.6), RF = V(0.6, -2.7, 1.7), Head = V(16, 44, 0) },
	{ At = 0.7, Turn = V(9, -36, -15), Mid = V(-0.1, 0, 0.8), Arm = 2.42, LH = HELD.Left, RH = V(1.6, 0.6, 0.9), LF = V(-0.5, -2.4, -0.4), RF = V(0.8, -2.9, 0.6), Head = V(20, 26, 0) },
	{ At = 0.82, Turn = V(3, -10, -9), Mid = V(-0.05, 0, 0.45), Arm = 2.42, LH = HELD.Left, RH = V(0.95, 2.4, 0), LF = V(-0.65, -2.3, -0.45), RF = V(0.7, -2.6, -0.3), Head = V(24, 4, 0) },
	{ At = 0.9, Turn = V(5, 0, -4), Mid = V(0, 0, 0.45), Arm = 2.45, LH = HELD.Left, RH = HELD.Right, LF = V(-0.65, -2.3, -0.45), RF = V(0.7, -2.4, -0.45), Head = V(16, 0, 0) },
	{ At = 1.06, Turn = V(15, 3, 1), Mid = V(0, 0, 0.65), Arm = 2.65, LH = HELD.Left, RH = HELD.Right, LF = V(-0.65, -2.2, -0.5), RF = V(0.65, -2.7, -0.4), Head = V(-20, 0, 0) },
	{ At = 1.24, Turn = V(10, 0, 0), Mid = V(0, 0, 0.56), Arm = 2.52, LH = HELD.Left, RH = HELD.Right, LF = V(-0.6, -1.95, -0.6), RF = V(0.6, -2, -0.6), Head = V(8, 0, 0) },
	{ At = 1.45, Turn = V(8, 0, 0), Mid = V(0, 0, 0.53), Arm = 2.45, LH = HELD.Left, RH = HELD.Right, LF = V(-0.55, -1.85, -0.65), RF = V(0.55, -1.85, -0.65), Head = V(30, 0, 0) },
}

--@ The hands out for the edge on the way down to it, held until they have it
local REACH = {
	BOTH[1],
	{ At = 0.4, Turn = V(-18, 0, 0), Mid = V(0, 0, 0.3), Arm = 1.5, LH = V(-0.65, 1.3, -1.35), RH = V(0.65, 1.1, -1.4), LF = V(-0.6, -2.3, 1.4), RF = V(0.6, -2.4, 1), Head = V(16, 0, 0), Reaching = true },
	{ At = 0.8, Turn = V(-14, 0, 0), Mid = V(0, 0, 0.3), Arm = 1.5, LH = V(-0.65, 1.15, -1.35), RH = V(0.65, 1.15, -1.35), LF = V(-0.6, -2.4, 1), RF = V(0.6, -2.2, 1.3), Head = V(20, 0, 0) },
}

local LIMBS = {
	{ Part = "Left Arm", To = "LH", From = V(-1.1, 0.6, 0) },
	{ Part = "Right Arm", To = "RH", From = V(1.1, 0.6, 0) },
	{ Part = "Left Leg", To = "LF", From = V(-0.5, -1, 0) },
	{ Part = "Right Leg", To = "RF", From = V(0.5, -1, 0) },
}

local ServerStorage = game:GetService("ServerStorage")
local clips = game:GetService("ReplicatedStorage").Storage.Animations.Player.Movement.Climbing
local dummy = ServerStorage.NPCs.Dummy

local joints: { [string]: Motor6D } = {}

for _, joint in dummy:GetDescendants() do
	if joint:IsA("Motor6D") and joint.Part0 and joint.Part1 then
		joints[joint.Part1.Name] = joint
	end
end

local function limb(from: Vector3, to: Vector3, right: Vector3): CFrame
	local up = (from - to).Unit
	local across = (right - up * right:Dot(up)).Unit

	return CFrame.fromMatrix(to + up, across, up)
end

local function spline(a: number, b: number, c: number, d: number, times: { number }, t: number): number
	local span = times[3] - times[2]
	local first = (c - a) / math.max(times[3] - times[1], 1e-3) * span
	local last = (d - b) / math.max(times[4] - times[2], 1e-3) * span

	return (2 * t ^ 3 - 3 * t ^ 2 + 1) * b + (t ^ 3 - 2 * t ^ 2 + t) * first + (3 * t ^ 2 - 2 * t ^ 3) * c + (t ^ 3 - t ^ 2) * last
end

--@ The keys at a moment. A hand is held still between two keys that have it on the ledge
local function at(keys, now: number)
	local index = 1

	while index < #keys - 1 and now >= keys[index + 1].At do
		index += 1
	end

	local a, b, c, d = keys[math.max(index - 1, 1)], keys[index], keys[index + 1], keys[math.min(index + 2, #keys)]
	local t = math.clamp((now - b.At) / (c.At - b.At), 0, 1)
	local times = { a.At, b.At, c.At, d.At }
	local out = { Reach = if not b.Reaching then 0 elseif keys == REACH then 1 else 1 - t }

	out.Arm = spline(a.Arm, b.Arm, c.Arm, d.Arm, times, t)

	for _, name in { "Turn", "Mid", "LH", "RH", "LF", "RF", "Head" } do
		if b[name] == c[name] then
			out[name] = b[name]
			continue
		end

		out[name] = V(
			spline(a[name].X, b[name].X, c[name].X, d[name].X, times, t),
			spline(a[name].Y, b[name].Y, c[name].Y, d[name].Y, times, t),
			spline(a[name].Z, b[name].Z, c[name].Z, d[name].Z, times, t)
		)
	end

	return out
end

local function placed(key): { [string]: CFrame }
	local turn = CFrame.Angles(0, math.rad(key.Turn.Y), 0) * CFrame.Angles(math.rad(key.Turn.X), 0, math.rad(key.Turn.Z))
	local shoulder = turn * LIMBS[1].From
	local hand: Vector3 = key.LH
	local flat = V(key.Mid.X + shoulder.X - hand.X, 0, key.Mid.Z + shoulder.Z - hand.Z)
	local down = math.sqrt(math.max(key.Arm ^ 2 - flat.Magnitude ^ 2, 0.1))
	local hung = hand.Y - down - shoulder.Y
	local torso = CFrame.new(key.Mid.X, hung + (0 - hung) * key.Reach, key.Mid.Z) * turn
	local parts = { Torso = torso }

	parts.Head = torso * CFrame.new(0, 1, 0) * CFrame.Angles(0, math.rad(key.Head.Y), 0) * CFrame.Angles(math.rad(key.Head.X), 0, 0) * CFrame.new(0, 0.5, 0)

	for _, one in LIMBS do
		parts[one.Part] = limb(torso * one.From, key[one.To], torso.RightVector)
	end

	return parts
end

local function transforms(parts): { [string]: CFrame }
	local found = { Torso = joints.Torso.C0:Inverse() * parts.Torso * joints.Torso.C1 }

	for name, joint in joints do
		if name ~= "Torso" and parts[name] then
			found[name] = joint.C0:Inverse() * parts.Torso:Inverse() * parts[name] * joint.C1
		end
	end

	return found
end

local function hanging(): { [string]: CFrame }
	local sequence = game:GetService("KeyframeSequenceProvider"):GetKeyframeSequenceAsync(clips.CatHang.AnimationId)
	local first: Keyframe? = nil

	for _, frame in sequence:GetKeyframes() do
		if not first or frame.Time < first.Time then
			first = frame
		end
	end

	local found = {}

	for _, pose in (first :: Keyframe):GetDescendants() do
		if pose:IsA("Pose") and joints[pose.Name] then
			found[pose.Name] = pose.CFrame
		end
	end

	return found
end

local HANG = hanging()

--@ How each limb of the hang is turned about its own length, which where its ends are doesn't say
local TWIST = {}

do
	local torso = joints.Torso.C0 * HANG.Torso * joints.Torso.C1:Inverse()

	for _, one in LIMBS do
		local joint = joints[one.Part]
		local real = torso * joint.C0 * HANG[one.Part] * joint.C1:Inverse()
		local _, turn = (limb(real * V(0, 1, 0), real * V(0, -1, 0), torso.RightVector):Inverse() * real):ToEulerAnglesYXZ()
		TWIST[one.Part] = CFrame.Angles(0, turn, 0)
	end
end

local function posed(keys, now: number): { [string]: CFrame }
	local parts = placed(at(keys, now))

	for _, one in LIMBS do
		parts[one.Part] *= TWIST[one.Part]
	end

	local found = transforms(parts)
	if keys == REACH then return found end

	local share = math.clamp((now - keys[#keys].At + BLEND) / BLEND, 0, 1)
	share = share * share * (3 - 2 * share)

	for name, pose in found do
		found[name] = pose:Lerp(HANG[name], share)
	end

	return found
end

local function mirrored(poses: { [string]: CFrame }): { [string]: CFrame }
	local found = {}

	for name, pose in poses do
		local other = if name:find("Left") then name:gsub("Left", "Right") elseif name:find("Right") then name:gsub("Right", "Left") else name
		local joint, onto = joints[name], joints[other]
		local across = joint.C0 * pose * joint.C1:Inverse()
		local x, y, z, xx, xy, xz, yx, yy, yz, zx, zy, zz = across:GetComponents()

		found[other] = onto.C0:Inverse() * CFrame.new(-x, y, z, xx, -xy, -xz, -yx, yy, yz, -zx, zy, zz) * onto.C1
	end

	return found
end

local function clip(name: string, keys, mirror: boolean): KeyframeSequence
	local sequence = Instance.new("KeyframeSequence")
	sequence.Name = name
	sequence.Loop = keys == REACH
	sequence.Priority = Enum.AnimationPriority.Action3

	local length = keys[#keys].At

	for index = 0, math.ceil(length * RATE) do
		local now = math.min(index / RATE, length)
		local poses = posed(keys, now)

		if mirror then
			poses = mirrored(poses)
		end

		local frame = Instance.new("Keyframe")
		frame.Time = now

		local root = Instance.new("Pose")
		root.Name = "HumanoidRootPart"
		root.Weight = 0

		local torso = Instance.new("Pose")
		torso.Name = "Torso"
		torso.CFrame = poses.Torso

		for part, pose in poses do
			if part == "Torso" then continue end

			local one = Instance.new("Pose")
			one.Name = part
			one.CFrame = pose
			torso:AddSubPose(one)
		end

		root:AddSubPose(torso)
		frame:AddPose(root)
		sequence:AddKeyframe(frame)
	end

	return sequence
end

local function show(name: string, poses: { [string]: CFrame }, origin: CFrame, parent: Instance)
	local body = dummy:Clone()
	body.Name = name

	for _, item in body:GetDescendants() do
		if item:IsA("BasePart") then
			item.Anchored = true
		elseif item:IsA("LuaSourceContainer") then
			item:Destroy()
		end
	end

	local torso = origin * joints.Torso.C0 * poses.Torso * joints.Torso.C1:Inverse()
	local moved = { HumanoidRootPart = origin, Torso = torso }

	for part, pose in poses do
		if part ~= "Torso" then
			moved[part] = torso * joints[part].C0 * pose * joints[part].C1:Inverse()
		end
	end

	for part, place in moved do
		local limbPart = body:FindFirstChild(part)
		if limbPart then
			limbPart.CFrame = place
		end
	end

	for _, item in body:GetChildren() do
		if item:IsA("Accessory") or item:IsA("Tool") then
			item:Destroy()
		end
	end

	body.Parent = parent
end

local folder = ServerStorage.Animations:FindFirstChild("ClimbCatch") or Instance.new("Folder")
folder.Name = "ClimbCatch"
folder:ClearAllChildren()
folder.Parent = ServerStorage.Animations

clip("ClimbReach", REACH, false).Parent = folder
clip("ClimbCatch", BOTH, false).Parent = folder
clip("ClimbCatchLeft", TORN, false).Parent = folder
clip("ClimbCatchRight", TORN, true).Parent = folder

if PREVIEW then
	local old = workspace:FindFirstChild("ClimbCatchPreview")
	if old then old:Destroy() end

	local row = Instance.new("Model")
	row.Name = "ClimbCatchPreview"

	for line, keys in { BOTH, TORN } do
		local base = V(0, 2000 - line * 12, 0)
		local wall = Instance.new("Part")
		wall.Anchored = true
		wall.Size = V(#SHOWN * 6, 9, 1)
		wall.CFrame = CFrame.new(base + V(#SHOWN * 3 - 3, 3 - 4.5, -1))
		wall.Color = Color3.fromRGB(120, 116, 110)
		wall.Material = Enum.Material.SmoothPlastic
		wall.Parent = row

		for index, now in SHOWN do
			if now <= keys[#keys].At then
				show(`{line}@{now}`, posed(keys, now), CFrame.new(base + V((index - 1) * 6, if now < 0.08 then 2.2 * (1 - now / 0.08) ^ 2 else 0, 0)), row)
			end
		end
	end

	row.Parent = workspace
end

return `{#folder:GetChildren()} clips`
