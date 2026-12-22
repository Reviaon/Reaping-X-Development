--[[@
	**Carrier**: the retrieval helicopter's flight, worked out the same way by the server and every client
	- **From its plan** (`CharacterLibrary/RetrievalLibrary.Plan`): `Pose` is where its hatch's mouth is, and which way it faces, at any server time (`Flight`); nothing about it moves over the network
	- **The way in** (`Approach`): a smooth curve through the plan's `Path`, flown at a set pace (out of the border fast, flat out, then one long flare); `Inbound` is how long a path takes, `Velocity` how fast it is going and `Floor` the highest thing under it, at any time
	- **`Add` / `Remove`:** the flights in the air on this machine (`RetrievalService` on the server, `RetrievalHandler` on clients)
	- **`Crossing`:** where a segment first goes into a flight's hull (`Config.Hull`), for shots at it, with how fast the hull is moving there; free while nothing is flying
	- **`Struck`** fires on this machine only, when a shot it draws hits a hull
	- **`Wash`** is how hard its rotors blow on the ground under it, 0 to 1, by its height; **`Gust`** is how hard any flight blows at a point
	- **`Guns`:** where the turret turns about
]]
local RetrievalLibrary = require("@game/ReplicatedStorage/Libraries/CharacterLibrary/RetrievalLibrary")

local Approach = require("@self/Approach")
local Config = require("@self/Config")
local Flight = require("@self/Flight")
local Types = require("@self/Types")

local Carrier = {
	Config = Config,
	Pose = Flight.Pose,
	Still = Flight.Still,
	Velocity = Flight.Velocity,
	Floor = Flight.Floor,
	Inbound = Approach.Time,
}

type Plan = RetrievalLibrary.Plan

local STEP = 0.05

local struck = Instance.new("BindableEvent")
Carrier.Struck = struck.Event

local flying: { [number]: Plan } = {}

function Carrier.Add(plan: Plan)
	flying[plan.Id] = plan
end

function Carrier.Remove(id: number)
	flying[id] = nil
end

function Carrier.Plan(id: number): Plan?
	return flying[id]
end

function Carrier.All(): { [number]: Plan }
	return flying
end

function Carrier.Guns(pose: CFrame): Vector3
	return pose * (Config.Turret * Config.Scale)
end

local function drift(plan: Plan, now: number): Vector3
	return (Flight.Position(plan, now + STEP) - Flight.Position(plan, now - STEP)) / (STEP * 2)
end

local function enter(from: Vector3, delta: Vector3, box: Types.Box): (number?, Vector3)
	local at, half = box.At * Config.Scale, box.Size * (Config.Scale / 2)
	local near, far, normal = -math.huge, math.huge, Vector3.yAxis

	for _, axis in { Vector3.xAxis, Vector3.yAxis, Vector3.zAxis } do
		local start, step, reach = (from - at):Dot(axis), delta:Dot(axis), half:Dot(axis)

		if math.abs(step) < 1e-6 then
			if math.abs(start) > reach then return nil, normal end
			continue
		end

		local one, two = (-reach - start) / step, (reach - start) / step

		if math.min(one, two) > near then
			near = math.min(one, two)
			normal = axis * -math.sign(step)
		end

		far = math.min(far, math.max(one, two))
	end

	return if near <= far and near >= 0 and near <= 1 then near else nil, normal
end

function Carrier.Crossing(a: Vector3, b: Vector3, now: number): Types.Strike?
	local best: Types.Strike? = nil

	for id, plan in flying do
		if now < plan.Start or now >= plan.Gone then continue end

		local reach = Config.Span * Config.Scale + (b - a).Magnitude
		if (Flight.Position(plan, now) - a).Magnitude > reach then continue end

		local pose = Flight.Pose(plan, now)
		local from = pose:PointToObjectSpace(a)
		local delta = pose:PointToObjectSpace(b) - from

		for _, box in Config.Hull do
			local share, normal = enter(from, delta, box)

			if share and (not best or share < best.Share) then
				best = { Id = id, Share = share, Position = a:Lerp(b, share), Normal = pose:VectorToWorldSpace(normal), Velocity = drift(plan, now) }
			end
		end
	end

	return best
end

function Carrier.Wash(height: number): number
	local wash = Config.Wash
	local share = math.clamp((height - wash.Full) / math.max(wash.None - wash.Full, 1e-3), 0, 1)

	return 1 - share * share * (3 - 2 * share)
end

function Carrier.Gust(point: Vector3, now: number): number
	local wash = Config.Wash
	local strongest = 0

	for _, plan in flying do
		if now < plan.Start or now >= plan.Gone then continue end

		local at, floor = Flight.Position(plan, now), Flight.Floor(plan, now)
		local away = Vector3.new(point.X - at.X, 0, point.Z - at.Z).Magnitude

		if away < wash.Radius and math.abs(point.Y - floor) <= wash.Height then
			strongest = math.max(strongest, Carrier.Wash(at.Y - floor) * (1 - away / wash.Radius))
		end
	end

	return strongest
end

function Carrier.Strike(strike: Types.Strike)
	struck:Fire(strike.Id, strike.Position, strike.Normal)
end

return Carrier
