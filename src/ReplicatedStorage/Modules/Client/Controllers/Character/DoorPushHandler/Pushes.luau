local RunService = game:GetService("RunService")

local Doors = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Doors")

local Arm = require("./Arm")
local Bearing = require("./Bearing")
local Body = require("./Body")
local Config = require("./Config")
local Held = require("./Held")
local Smooth = require("./Smooth")
local Types = require("./Types")

local Pushes = {}

local pushing: { [Model]: Types.Push } = {}

local function taken(character: Model): boolean
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
	if not humanoid or humanoid.Health <= 0 or not animator then return true end

	for _, track in animator:GetPlayingAnimationTracks() do
		if track.Priority == Config.Yields and track.WeightTarget > 0 then return true end
	end

	return false
end

local function drop(push: Types.Push)
	Held.Drop(push.Arm)

	if push.Body then
		Body.Drop(push.Body)
	end
end

local function pulls(leaf: Instance, from: Vector3): boolean
	local plan = Doors.Read(leaf)
	if not plan then return false end

	local now = workspace:GetServerTimeNow()
	local swinging = now < plan.Start + plan.Seconds
	if not swinging and plan.To == 0 then return false end

	local first = Doors.Handle(leaf, now, if swinging then plan.From else plan.To)
	local last = Doors.Handle(leaf, now, if swinging then plan.To else 0)
	if not first or not last then return false end

	return (first - from).Magnitude - (last - from).Magnitude > Config.Pull.Nearer
end

local function step(character: Model, push: Types.Push, now: number, dt: number): boolean
	local times = Config.Times
	local target = Doors.Handle(push.Leaf, workspace:GetServerTimeNow())
	local torso = push.Arm.Joint.Part0
	if not target or not torso or not torso:IsDescendantOf(workspace) then return false end

	local age = now - push.Started

	if age < push.Release and taken(character) then
		push.Release = age
	end

	if age >= push.Release + times.Return then return false end

	if not push.Settled then
		push.Pulls = pulls(push.Leaf, push.Root.Position)
		push.Settled = age >= times.Touch
	end

	local weight = Smooth(age / times.In) * (1 - Smooth((age - push.Release) / times.Return))
	local drawn = if push.Pulls then Smooth((age - times.Touch) / Config.Pull.Seconds) else 0
	local frame, yaw = torso.CFrame, 0

	push.Bearing = Bearing.Near(Bearing.Of(push.Root.CFrame:PointToObjectSpace(target), push.Sign), push.Bearing)

	push.Help = Body.Help(push.Help, push.Bearing, dt)

	if push.Body then
		frame, yaw = Body.Step(push.Body, push.Root, push.Sign, push.Help, age, push.Pulls, drawn, weight)
	end

	local base = Held.Read(push.Arm)
	local pose, beyond = Arm.Pose(push.Arm.Joint, push.Sign, frame, target, push.Bearing - yaw, age, drawn)

	Held.Write(push.Arm, base:Lerp(pose, weight))

	local round = push.Bearing - yaw
	local passed = round > Config.Behind + Config.Past or round < -Config.Across - Config.Past

	if age >= times.Least and age < push.Release and (push.Pulls or passed or beyond > Config.Follow) then
		push.Release = if push.Pulls then math.max(age, times.Touch + Config.Pull.Seconds) else age
	end

	return true
end

function Pushes.Start(character: Model, prompt: ProximityPrompt)
	local root = character.PrimaryPart
	local torso = character:FindFirstChild(Config.Torso)
	local leaf = Doors.Leaf(prompt)
	local handle = leaf and Doors.Handle(leaf, workspace:GetServerTimeNow())
	if not root or not torso or not leaf or not handle or taken(character) then return end

	local before = pushing[character]

	if before then
		drop(before)
		pushing[character] = nil
	end

	local toward = root.CFrame:PointToObjectSpace(handle)
	local side = if toward.X >= 0 then Config.Right else Config.Left
	local arm = Held.new(torso, side.Joint)
	if not arm then return end

	pushing[character] = {
		Root = root,
		Leaf = leaf,
		Sign = side.Sign,
		Arm = arm,
		Body = if character:GetAttribute(Config.Body.Owner) == nil then Body.new(root, torso) else nil,
		Started = os.clock(),
		Release = Config.Times.Most,
		Bearing = Bearing.Of(toward, side.Sign),
		Help = 0,
		Pulls = false,
		Settled = false,
	}
end

function Pushes.Run()
	RunService.PreSimulation:Connect(function(dt: number)
		local now = os.clock()

		for character, push in pushing do
			if not character.Parent or not step(character, push, now, dt) then
				drop(push)
				pushing[character] = nil
			end
		end
	end)
end

return Pushes
