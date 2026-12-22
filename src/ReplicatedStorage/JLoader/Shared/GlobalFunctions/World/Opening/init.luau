--[[@
	**Opening**: the arena's opening scene in one tribute room, worked out the same way by the server and every client
	- **The plan** is attributes on the room (`OpeningService` writes them): the server time it starts and how long each part takes, so every client draws the same smooth motion with nothing ticking over the network
	- **Pose** gives the glass's place and how far the platform has risen at any time
	- **Apply** puts the room's glass, platform and piston there; the piston grows by the platform's own rise, so the two never part
]]
local Config = require("@self/Config")
local Types = require("@self/Types")

local Opening = {}

Opening.Config = Config

export type Plan = Types.Plan
export type Rest = Types.Rest
export type Times = Types.Times

local function smooth(value: number): number
	return value * value * (3 - 2 * value)
end

local function travel(progress: number): number
	local share = math.clamp(Config.Ease, 0, 0.5)
	if share == 0 then return progress end

	local speed = 1 / (1 - share)

	if progress < share then
		return speed * progress * progress / (2 * share)
	elseif progress > 1 - share then
		return 1 - speed * (1 - progress) * (1 - progress) / (2 * share)
	end

	return speed * (progress - share / 2)
end

local function progressOf(elapsed: number, seconds: number): number
	if seconds <= 0 then return if elapsed >= 0 then 1 else 0 end

	return math.clamp(elapsed / seconds, 0, 1)
end

local function swing(from: CFrame, to: CFrame, middle: Vector3, alpha: number): CFrame
	local a, b = from.Position - middle, to.Position - middle
	local start = math.atan2(a.Z, a.X)
	local turn = (math.atan2(b.Z, b.X) - start + math.pi) % (math.pi * 2) - math.pi
	local angle = start + turn * alpha
	local radius = math.lerp(Vector2.new(a.X, a.Z).Magnitude, Vector2.new(b.X, b.Z).Magnitude, alpha)
	local offset = Vector3.new(math.cos(angle) * radius, math.lerp(a.Y, b.Y, alpha), math.sin(angle) * radius)

	return from.Rotation:Lerp(to.Rotation, alpha) + middle + offset
end

function Opening.Find(room: Instance, path: { string }): Instance?
	local found: Instance? = room

	for _, name in path do
		found = found and found:FindFirstChild(name)
	end

	return found
end

function Opening.Part(room: Instance, path: { string }): BasePart?
	local found = Opening.Find(room, path)

	return if found and found:IsA("BasePart") then found else nil
end

function Opening.WriteRest(room: Instance, rest: Rest)
	for key, name in Config.Attributes.Rest do
		room:SetAttribute(name, (rest :: any)[key])
	end
end

function Opening.ReadRest(room: Instance): Rest?
	local rest: { [string]: any } = {}

	for key, name in Config.Attributes.Rest do
		local value = room:GetAttribute(name)
		if value == nil then return nil end

		rest[key] = value
	end

	return rest :: any
end

function Opening.WritePlan(room: Instance, plan: Plan?)
	if plan then
		for key, name in Config.Attributes.Times do
			room:SetAttribute(name, (plan :: any)[key])
		end
	end

	room:SetAttribute(Config.Attributes.Start, if plan then plan.Start else nil)
end

function Opening.ReadPlan(room: Instance): Plan?
	local start = room:GetAttribute(Config.Attributes.Start)
	if typeof(start) ~= "number" then return nil end

	local plan: { [string]: number } = { Start = start }

	for key, name in Config.Attributes.Times do
		local value = room:GetAttribute(name)
		plan[key] = if typeof(value) == "number" then value else (Config.Times :: any)[key]
	end

	return plan :: any
end

function Opening.Length(times: Times): number
	return times.Close + times.Seal + times.Rise
end

function Opening.Pose(rest: Rest, plan: Plan?, now: number): (CFrame, Vector3)
	if not plan then return rest.DoorFrom, Vector3.zero end

	local elapsed = now - plan.Start
	local closed = smooth(progressOf(elapsed, plan.Close))
	local risen = travel(progressOf(elapsed - plan.Close - plan.Seal, plan.Rise))

	return swing(rest.DoorFrom, rest.DoorTo, rest.PlatformFrom.Position, closed),
		(rest.PlatformTo.Position - rest.PlatformFrom.Position) * risen
end

function Opening.Left(rest: Rest, plan: Plan?, now: number): number
	local _, lift = Opening.Pose(rest, plan, now)

	return (rest.PlatformTo.Position - rest.PlatformFrom.Position).Magnitude - lift.Magnitude
end

function Opening.Apply(room: Instance, rest: Rest, plan: Plan?, now: number)
	local doorAt, lift = Opening.Pose(rest, plan, now)
	local door = Opening.Part(room, Config.Paths.Door)
	local platform = Opening.Part(room, Config.Paths.Platform)
	local piston = Opening.Part(room, Config.Paths.Piston)

	if door then
		door.CFrame = doorAt
	end

	if platform then
		platform.CFrame = rest.PlatformFrom + lift
	end

	if piston then
		piston.Size = rest.PistonSize + Vector3.xAxis * lift.Magnitude
		piston.CFrame = rest.PistonFrom + lift / 2
	end
end

function Opening.StandAt(rest: Rest, plan: Plan?, now: number, height: number): CFrame
	local _, lift = Opening.Pose(rest, plan, now)

	return rest.Stand + lift + Vector3.yAxis * height
end

return Opening
