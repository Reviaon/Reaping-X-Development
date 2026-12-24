--[[@
	**Body**: one mob's bones, bent on top of whatever clip is playing
	- **Curve:** how fast it turns bends the spine into the turn and the tail round behind it
	- **Look:** the head and neck go toward `MobLook`, or aside from a wall in the way (`Avoid`), which holds under any clip but a paired one
	- **Up and down:** it lifts its head to someone above it, keeps it level on a slope, and clear of one it is about to step onto (`Slope`)
	- **Low:** while it stalks, head under its shoulders (`low` in `bend`), eyes still up
	- **On top of the clip:** a bone the animator didn't write this frame is bent from the clip's last pose, never from its own last bend
]]
local MobLibrary = game:GetService("ReplicatedStorage"):WaitForChild("Libraries"):WaitForChild("MobLibrary")

local PairSceneService = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Combat/PairSceneService")
local MobTypes = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Character/MobTypes")

local Avoid = require("./Avoid")
local Config = require("./Config")
local Slope = require("./Slope")
local Types = require("./Types")

local Body = {}

local NONE = 0.05

local bends: { [string]: MobTypes.Bend | false } = {}

local function wrap(angle: number): number
	return (angle + 180) % 360 - 180
end

local function bendOf(name: string): MobTypes.Bend?
	local known = bends[name]

	if known == nil then
		local entry = MobLibrary:FindFirstChild(name)
		local module = entry and entry:FindFirstChild(Config.Folder)

		known = if module and module:IsA("ModuleScript") then require(module) :: any else false
		bends[name] = known
	end

	return known or nil
end

function Body.Bends(model: Model): boolean
	local name = model:GetAttribute(Config.Mob)
	return typeof(name) == "string" and bendOf(name) ~= nil
end

function Body.Find(model: Model): Types.Body?
	local name = model:GetAttribute(Config.Mob)
	local bend = if typeof(name) == "string" then bendOf(name) else nil
	local root = model:FindFirstChild("HumanoidRootPart")
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if not bend or not humanoid or not root or not root:IsA("BasePart") then return nil end

	local joints: { Types.Joint } = {}
	local neck = model:FindFirstChild(bend.neck, true)

	for _, entry in bend.bones do
		local bone = model:FindFirstChild(entry.name, true)
		if not bone or not bone:IsA("Bone") then return nil end

		table.insert(joints, { Bone = bone, Turn = entry.turn or 0, Look = entry.look or 0, Low = entry.low or 0 })
	end

	return {
		Model = model,
		Root = root,
		Humanoid = humanoid,
		Animator = humanoid:FindFirstChildOfClass("Animator"),
		Bend = bend,
		Joints = joints,
		Rate = 0,
		Curve = 0,
		Look = 0,
		Tilt = 0,
		Low = 0,
		Weight = 0,
		Busy = false,
		Held = false,
		Neck = if neck and neck:IsA("Bone") then neck else nil,
		Rise = 0,
		DodgeAt = 0,
		DodgeUntil = 0,
		DodgeSide = 1,
		WatchAt = 0,
		Posed = false,
	}
end

local function held(body: Types.Body): boolean
	if body.Humanoid.Health <= 0 or PairSceneService.IsInScene(body.Model) then return true end

	for name in Config.Off do
		if body.Model:GetAttribute(name) == true then return true end
	end

	return false
end

local function busy(body: Types.Body): boolean
	local animator = body.Animator
	if not animator then return false end

	for _, track in animator:GetPlayingAnimationTracks() do
		local priority = track.Priority

		if priority ~= Enum.AnimationPriority.Core and priority.Value >= Enum.AnimationPriority.Action.Value and track.WeightTarget > 0 then
			return true
		end
	end

	return false
end

local function follow(from: number, to: number, rate: number, dt: number): number
	return from + (to - from) * (1 - math.exp(-rate * dt))
end

function Body.Rest(body: Types.Body)
	if not body.Posed then return end

	for _, joint in body.Joints do
		if joint.Written and joint.Base and joint.Bone.Transform == joint.Written then
			joint.Bone.Transform = joint.Base
		end

		joint.Written, joint.Base = nil, nil
	end

	body.Posed = false
	body.Yaw = nil
	body.Rate, body.Curve, body.Look, body.Weight = 0, 0, 0, 0
	body.Tilt, body.Low = 0, 0
end

local function rise(body: Types.Body, slope: Types.Slope?): number
	local settings = Config.Avoid
	local nose = body.Model:GetAttribute(settings.Nose)
	if not slope or not body.Neck or type(nose) ~= "number" then return 0 end

	local risen = Slope.Ahead(slope, nose + settings.Ahead)
	if risen < settings.Rise then return 0 end

	local neck = body.Root.CFrame:PointToObjectSpace(body.Neck.TransformedWorldCFrame.Position)

	return math.min(math.deg(math.atan2(risen, math.max(nose + neck.Z, 1))), settings.Most)
end

local function dodge(body: Types.Body, wanted: number, now: number, near: boolean, slope: Types.Slope?)
	if body.Held or not near then
		body.Dodge = nil
		body.Rise = 0
		return
	end

	if now < body.DodgeAt then return end
	body.DodgeAt = now + Config.Avoid.Every

	body.Rise = rise(body, slope)

	local angle = Avoid.Angle(body, wanted, if slope then slope.Velocity.Magnitude else 0)

	if angle then
		body.Dodge = angle
		body.DodgeUntil = now + Config.Avoid.Hold
	elseif now >= body.DodgeUntil then
		body.Dodge = nil
	end
end

function Body.Step(body: Types.Body, now: number, dt: number, near: boolean, slope: Types.Slope?)
	local look = body.Root.CFrame.LookVector
	local yaw = math.deg(math.atan2(-look.X, -look.Z))

	if now >= body.WatchAt then
		body.WatchAt = now + Config.Watch
		body.Held = held(body)
		body.Busy = body.Held or busy(body)
	end

	local bend = body.Bend
	local rate = if body.Yaw then math.rad(wrap(yaw - body.Yaw)) / dt else 0
	local toward = body.Model:GetAttribute(Config.Attribute)
	local gazing = typeof(toward) == "Vector3"
	local aside = if gazing then math.clamp(wrap(toward.X - yaw), -bend.look, bend.look) else 0
	local lift = if gazing then toward.Y else 0
	local low = if gazing and not body.Busy and (toward.Z == Config.Marks.Low or toward.Z == Config.Marks.LowGrowl) then 1 else 0

	body.Yaw = yaw
	body.Rate = follow(body.Rate, rate, Config.Turn, dt)
	body.Curve = follow(body.Curve, math.clamp(body.Rate * bend.curve, -bend.most, bend.most), Config.Curve, dt)
	dodge(body, if body.Busy then 0 else math.clamp(body.Curve + aside, -bend.look, bend.look), now, near, slope)

	local around = body.Dodge
	local pitch = if slope then math.deg(slope.Pitch) else 0

	body.Tilt = follow(body.Tilt, if body.Busy then 0 else math.clamp(lift - pitch * Config.Level + body.Rise, -bend.down, bend.up), if body.Rise > 0 then Config.Avoid.Rate else Config.Tilt, dt)
	body.Low = follow(body.Low, low, Config.Low, dt)

	body.Look = follow(body.Look, if around then around - body.Curve elseif body.Busy then 0 else aside, if around then Config.Avoid.Rate else Config.Look, dt)
	body.Weight = follow(body.Weight, if body.Held or body.Busy and not around then 0 else 1, Config.Fade, dt)

	local curve = body.Curve * body.Weight
	local gaze = math.clamp(curve + body.Look * body.Weight, -bend.look, bend.look) - curve

	local tilt = body.Tilt * body.Weight
	local sunk = body.Low * body.Weight

	if math.abs(curve) < NONE and math.abs(gaze) < NONE and math.abs(tilt) < NONE and sunk < 0.005 then
		curve, gaze, tilt, sunk = 0, 0, 0, 0
		if not body.Posed then return end
	end

	body.Posed = curve ~= 0 or gaze ~= 0 or tilt ~= 0 or sunk ~= 0

	local upright = body.Root.CFrame.UpVector
	local sideways = (body.Root.CFrame * CFrame.Angles(0, math.rad(curve + gaze), 0)).RightVector

	for _, joint in body.Joints do
		local bone = joint.Bone
		local base = if joint.Written and bone.Transform == joint.Written then joint.Base :: CFrame else bone.Transform

		if not body.Posed then
			bone.Transform = base
			joint.Written, joint.Base = nil, nil
			continue
		end

		local frame = bone.TransformedWorldCFrame
		local written = base * CFrame.fromAxisAngle(frame:VectorToObjectSpace(upright), math.rad(curve * joint.Turn + gaze * joint.Look))
		local nod = tilt * joint.Look + sunk * joint.Low

		if nod ~= 0 then
			written *= CFrame.fromAxisAngle(frame:VectorToObjectSpace(sideways), math.rad(nod))
		end

		bone.Transform = written
		joint.Written, joint.Base = bone.Transform, base
	end
end

return Body
