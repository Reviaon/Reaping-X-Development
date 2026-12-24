--[[@
	**Gaze**: which way a mob looks, apart from which way it stands, so it can look round with its head and not its whole body
	- **Set each think** by its state (`Gaze.At`, `Gaze.Glance`); with none set, a travelling mob looks where it is about to turn
	- **Walking away** from someone it gave up on (`Combat/Interest`), it looks back over its shoulder now and then
	- **Up and down** too: a wolf under a ledge lifts its head to whoever is on it
	- **Low** in states marked `Low`: the head sinks under the shoulders
	- **Sent** as world yaw, lift (degrees) and a mark (1 low, 2 growling, 3 both) in one attribute (`Attribute`), only when either angle moves `STEP`; `MobPoseHandler` turns the head and neck on each client
	- **Needs** `bend` in its library entry
]]
local Travel = require("./Movement/Travel")

local Gaze = {}

Gaze.Settings = {
	Attribute = "MobLook",
}

local STEP = 6
local AHEAD = 12
local FAR = 20
local BACK = { For = 15, Every = 4.6, Look = 1.5 }

local random = Random.new()

function Gaze.At(mob, point: Vector3?)
	mob.GazePoint = point
end

function Gaze.Glance(mob, data, now: number)
	local bend = mob.Config.bend
	if not bend then return end

	if not data.GlanceUntil or now >= data.GlanceUntil then
		local last = data.Glance or 0

		data.GlanceUntil = now + random:NextNumber(bend.glance.time[1], bend.glance.time[2])
		data.Glance = if last ~= 0 and random:NextNumber() < bend.glance.ahead
			then 0
			else random:NextNumber(0.35, 1) * bend.glance.angle * (if last ~= 0 then -math.sign(last) else if random:NextNumber() < 0.5 then -1 else 1)
	end

	if data.Glance ~= 0 then
		Gaze.At(mob, mob.Root.Position + (mob.Root.CFrame * CFrame.Angles(0, math.rad(data.Glance), 0)).LookVector * FAR)
	end
end

function Gaze.Begin(mob)
	mob.GazePoint = nil
	mob.Growling = false
end

local function back(mob)
	local left = mob.Blackboard.Left
	if not left or mob.GazePoint or mob.Target then return end

	local since = os.clock() - left.At

	if since < BACK.For and (since + mob.Serial * 0.9) % BACK.Every > BACK.Every - BACK.Look then
		mob.GazePoint = left.From
	end
end

function Gaze.Publish(mob)
	if not mob.Config.bend then return end

	back(mob)

	local yaw: number? = nil
	local lift = 0

	if mob.GazePoint then
		local offset = mob.GazePoint - mob.Root.Position
		local flat = math.sqrt(offset.X * offset.X + offset.Z * offset.Z)

		yaw = math.deg(math.atan2(-offset.X, -offset.Z))
		lift = math.round(math.deg(math.atan2(offset.Y, math.max(flat, 1))))
	else
		local off = Travel.Off(mob)

		if off and math.abs(math.deg(off)) > AHEAD then
			yaw = math.deg(mob.Course.Yaw + off)
		end
	end

	if yaw then
		yaw = math.round((yaw + 180) % 360 - 180)
	end

	local state = mob.Machine.State
	local low = (if state and state.Low then 1 else 0) + (if mob.Growling then 2 else 0)
	local sent = mob.GazeSent
	if not yaw and not sent then return end

	if yaw and sent and sent.Z == low then
		if math.abs((yaw - sent.X + 180) % 360 - 180) < STEP and math.abs(lift - sent.Y) < STEP then return end
	end

	local gaze = if yaw then Vector3.new(yaw, lift, low) else nil

	mob.GazeSent = gaze
	mob.Model:SetAttribute(Gaze.Settings.Attribute, gaze)
end

return Gaze
