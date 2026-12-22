local RetrievalLibrary = require("@game/ReplicatedStorage/Libraries/CharacterLibrary/RetrievalLibrary")
local Carrier = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Carrier")

local Config = require("./Config")
local Types = require("./Types")

local Hoist = {}

type Plan = RetrievalLibrary.Plan

local function smooth(value: number): number
	local x = math.clamp(value, 0, 1)
	return x * x * (3 - 2 * x)
end

local function between(value: number, from: number, to: number): number
	return smooth((value - from) / math.max(to - from, 1e-3))
end

local function flat(vector: Vector3, fallback: Vector3): Vector3
	local level = vector * Vector3.new(1, 0, 1)
	return if level.Magnitude > 1e-3 then level.Unit else fallback
end

local function clear(stow: CFrame): number
	return stow.Y + Config.Claw.Length * Carrier.Config.Scale
end

function Hoist.Heading(plan: Plan, still: CFrame): Vector3
	local along = flat(plan.Along, still.LookVector)
	return if along:Dot(still.LookVector) >= 0 then along else -along
end

function Hoist.Reach(plan: Plan, stow: CFrame): number
	return math.max(plan.Hover.Y + stow.Y - (plan.Ground.Y + Config.Claw.Hold * Carrier.Config.Scale), 0)
end

function Hoist.Out(plan: Plan, now: number, reach: number): number
	return reach * between(now, plan.Opened, plan.Lowered) * (1 - between(now, plan.Grabbed, plan.Raised))
end

function Hoist.Doors(plan: Plan, now: number): number
	return between(now, plan.Settled, plan.Opened) * (1 - between(now, plan.Raised, plan.Shut))
end

function Hoist.Grip(plan: Plan, now: number): number
	local shut = Config.Jaws.Shut
	local length = plan.Grabbed - plan.Lowered

	return between(now, plan.Lowered + length * shut.Min, plan.Lowered + length * shut.Max)
end

function Hoist.Jaws(plan: Plan, now: number, out: number, stow: CFrame): number
	local jaws = Config.Jaws
	local from = clear(stow)
	local open = if now < plan.Lowered then between(out, from, from + jaws.Spread) else 1 - Hoist.Grip(plan, now)

	return jaws.Fold + (jaws.Open - jaws.Fold) * open
end

function Hoist.Frame(heli: CFrame, stow: CFrame, out: number, reach: number, acceleration: Vector3, still: CFrame, heading: Vector3): (CFrame, number)
	local cable = Config.Cable
	local stowed = heli * stow
	if out <= 1e-3 then return stowed, 0 end

	local from = clear(stow)
	local free = between(out, stow.Y, from)
	local pin = between(out, reach - cable.Pin, reach)
	local swing = -acceleration * Vector3.new(1, 0, 1) * (cable.Swing * out * free)

	if swing.Magnitude > cable.MaxSwing then
		swing = swing.Unit * cable.MaxSwing
	end

	local up = heli.UpVector:Lerp(Vector3.yAxis, free).Unit
	local spot = (still * stow).Position - Vector3.yAxis * reach
	local position = (stowed.Position - up * out + swing):Lerp(spot, pin)

	local look = flat(heli.LookVector, still.LookVector)
	local turned = between(out, from, reach - cable.Pin) * math.atan2(look:Cross(heading).Y, look:Dot(heading))
	local turn = CFrame.Angles(0, turned, 0)
	local level = CFrame.lookAt(Vector3.zero, turn:VectorToWorldSpace(look))

	return (heli.Rotation * turn):Lerp(level, free) + position, turned
end

function Hoist.Stretch(rig: Types.Rig, turned: number, claw: CFrame)
	local cables, rest = rig.Cables, rig.CableRest
	if not cables or not rest then return end

	local top = rig.Root.CFrame * CFrame.Angles(0, turned, 0) * rest.Top
	local bottom = claw * rest.Bottom
	local line = top - bottom
	local length = math.max(line.Magnitude, 0.05)
	local up = line / length
	local back = -(claw.LookVector - up * claw.LookVector:Dot(up)).Unit

	cables.Size = Vector3.new(rest.Size.X, length, rest.Size.Z)
	cables.CFrame = CFrame.fromMatrix((top + bottom) / 2, up:Cross(back), up, back) * rest.Turn
end

return Hoist
