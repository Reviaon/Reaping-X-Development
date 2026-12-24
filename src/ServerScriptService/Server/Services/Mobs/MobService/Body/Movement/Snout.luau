--[[@
	**Snout**: keeps a long mob's head out of walls and trees. Its collider stops at the chest, so nothing else would
	- **For any mob** whose head reaches further than its collider (`Body.Nose`, measured by `Body/Rig`); the rest never ask
	- **Feels ahead** along the way it points, further the faster it goes. Slopes and anything it is about to hop don't count
	- **`Travel` steers round** what it finds, toward the opener side (`Side`)
	- **A turn waits** (`Tight`) while its head would swing into something at that side: it walks on until it is past
	- **Backs off** (`Back`) when the head is already in something, in a fight too, then carries on
	- **The last few studs** are the neck's: each client turns the head aside (`MobPoseHandler/Avoid`)
]]
local Obstacles = require("../../World/Obstacles")
local Vault = require("./Vault")

local Snout = {}

export type Feel = {
	Room: number,
	Span: number,
	Side: number,
}

local EVERY = 0.1
local OVERHANG = 0.75
local GIRTH = 0.42
local MARGIN = 5
local AHEAD = 0.55
local WALKABLE = 0.6
local WHISKER = math.rad(38)
local PREFER = 0.35
local SWEEP = { From = math.rad(12), Angle = math.rad(32), Past = 0.6 }
local BACK = { From = -0.4, To = 0.8, Speed = 7, Most = 1.1, Rest = 1.2 }

local function reachOf(mob, direction: Vector3, length: number): number
	local radius = mob.Body.Radius * GIRTH
	local hit = workspace:Spherecast(mob.Root.Position, radius, direction * length, Obstacles.Params())

	return if hit and hit.Normal.Y < WALKABLE then hit.Distance + radius else math.huge
end

local function sideOf(mob, look: Vector3, length: number, off: number?): number
	local left = math.min(reachOf(mob, CFrame.Angles(0, WHISKER, 0) * look, length), length)
	local right = math.min(reachOf(mob, CFrame.Angles(0, -WHISKER, 0) * look, length), length)
	local lean = length * PREFER
	local last = mob.Snout and mob.Snout.Side or 0

	if off and off ~= 0 then
		left += math.sign(off) * lean
	end

	left += last * lean

	return if left >= right then 1 else -1
end

local function tight(mob, look: Vector3): number?
	local off = mob.Course and mob.Course.Goal
	if not mob.Moving or mob.Stopping or not off or math.abs(off) < SWEEP.From then return nil end

	local side = math.sign(off)
	local length = mob.Body.Nose + SWEEP.Past

	return if reachOf(mob, CFrame.Angles(0, SWEEP.Angle * side, 0) * look, length) <= length then side else nil
end

function Snout.Feel(mob): Feel?
	local body = mob.Body
	if body.Nose - body.Front < OVERHANG then return nil end

	if mob.Halted or mob.Arc or mob.Vaulting then
		mob.Snout = nil
		mob.Tight = nil
		return nil
	end

	local now = os.clock()
	if now < (mob.SnoutAt or 0) then return mob.Snout end
	mob.SnoutAt = now + EVERY

	local look = mob.Root.CFrame.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	if flat.Magnitude < 1e-3 then return nil end

	local span = MARGIN + mob.Speed * AHEAD
	local length = body.Nose + span
	local reach = reachOf(mob, flat.Unit, length)

	mob.Tight = tight(mob, flat.Unit)

	if reach > length or mob.Moving and Vault.Plan(mob, flat.Unit, length) then
		mob.Snout = nil
		return nil
	end

	local course = mob.Course

	mob.Snout = { Room = reach - body.Nose, Span = span, Side = sideOf(mob, flat.Unit, length, course and course.Goal) }

	return mob.Snout
end

function Snout.Back(mob, feel: Feel?): number?
	local now = os.clock()
	local since = mob.BackingAt

	if since then
		if feel and feel.Room < BACK.To and now - since < BACK.Most and not mob.Surging then return BACK.Speed end

		mob.BackingAt = nil
		mob.BackRestAt = now + BACK.Rest

		return nil
	end

	if not feel or feel.Room > BACK.From or mob.Surging or now < (mob.BackRestAt or 0) then return nil end

	mob.BackingAt = now

	return BACK.Speed
end

return Snout
