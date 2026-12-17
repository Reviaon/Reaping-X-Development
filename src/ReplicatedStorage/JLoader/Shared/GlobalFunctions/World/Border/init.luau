--[[@
	**Border**: the arena's spherical shell, read the same way by the server and every client
	- **The plan** is written to Workspace attributes by `BorderService` (server): one move between two radii and centres over two server times. Nothing ticks over the network; everyone works the shell out from `GetServerTimeNow`
	- **Gap** is how far a point is inside the shell (negative outside); **Crossing** finds where a segment goes through it
	- **Pulse** fires `Struck` on this machine only, for whatever draws the shell (`BorderHandler`); a projectile's own flight pulses it on every client that draws that flight
]]
local Config = require("@self/Config")
local Types = require("@self/Types")

local Border = { Config = Config }

local struck = Instance.new("BindableEvent")
Border.Struck = struck.Event

local function number(name: string): number?
	local value = workspace:GetAttribute(name)
	return if typeof(value) == "number" then value else nil
end

local function vector(name: string): Vector3?
	local value = workspace:GetAttribute(name)
	return if typeof(value) == "Vector3" then value else nil
end

function Border.Plan(): Types.Plan?
	local names = Config.Attributes
	if workspace:GetAttribute(names.Active) ~= true then return nil end

	local centre, from, to = vector(names.Centre), number(names.From), number(names.To)
	local start, finish = number(names.Start), number(names.Finish)
	if not centre or not from or not to or not start or not finish then return nil end

	return {
		Centre = centre,
		CentreTo = vector(names.CentreTo) or centre,
		From = from,
		To = to,
		Start = start,
		Finish = finish,
	}
end

function Border.Progress(plan: Types.Plan, now: number?): number
	local at = now or workspace:GetServerTimeNow()
	if plan.Finish <= plan.Start then return if at >= plan.Finish then 1 else 0 end

	return math.clamp((at - plan.Start) / (plan.Finish - plan.Start), 0, 1)
end

function Border.At(now: number?): (Vector3?, number?)
	local plan = Border.Plan()
	if not plan then return nil, nil end

	local progress = Border.Progress(plan, now)

	return plan.Centre:Lerp(plan.CentreTo, progress), plan.From + (plan.To - plan.From) * progress
end

function Border.Gap(point: Vector3, now: number?): number?
	local centre, radius = Border.At(now)
	if not centre or not radius then return nil end

	return radius - (point - centre).Magnitude
end

function Border.Holds(gap: number): boolean
	return gap >= -Config.Escape
end

function Border.Inward(point: Vector3, now: number?): Vector3?
	local centre = Border.At(now)
	if not centre then return nil end

	local towards = centre - point
	return if towards.Magnitude > 1e-3 then towards.Unit else nil
end

function Border.Crossing(a: Vector3, b: Vector3, now: number?): Types.Crossing?
	local centre, radius = Border.At(now)
	if not centre or not radius then return nil end

	local delta = b - a
	local length = delta:Dot(delta)
	if length < 1e-8 then return nil end

	local offset = a - centre
	local half = offset:Dot(delta)
	local reach = offset:Dot(offset) - radius * radius
	local disc = half * half - length * reach
	if disc < 0 then return nil end

	local root = math.sqrt(disc)
	local share = if reach < 0 then (-half + root) / length else (-half - root) / length
	if share < 0 or share > 1 then return nil end

	local position = a + delta * share
	local inward = centre - position

	return {
		Share = share,
		Position = position,
		Inward = if inward.Magnitude > 1e-3 then inward.Unit else -delta.Unit,
	}
end

function Border.Pulse(position: Vector3, cause: Types.Cause, strength: number?)
	struck:Fire(position, cause, strength or 1)
end

return Border
