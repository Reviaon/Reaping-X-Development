local RunService = game:GetService("RunService")

local Ripples = require("../../../World/Ripples")
local Config = require("../Config")
local Types = require("../Types")
local Pool = require("./Pool")
local Stuck = require("./Stuck")

local Sink = {}

local SETTINGS: Types.Sink = Config.Water

local function spray(info: { [string]: any })
	require("@game/ReplicatedStorage/Modules/Effects/Movement/WaterSplash")(info)
end

function Sink.Splash(point: Vector3, velocity: Vector3)
	if not RunService:IsClient() then return end

	local splash = SETTINGS.Splash
	local ripple = SETTINGS.Ripple
	local travel = Vector3.new(velocity.X, 0, velocity.Z)

	Ripples.Emit(ripple.Kind, point, travel, { Scale = ripple.Scale })

	task.spawn(spray, { Position = point, Ripple = "", Splash = splash.Kind, Size = splash.Size, Volume = splash.Volume, Pitch = splash.Pitch })
end

local SURFACING_STEP = 1 / 30

function Sink.At(point: Vector3, velocity: Vector3, t: number): (Vector3, Vector3)
	local keep = velocity * SETTINGS.Keep
	local level = Vector3.new(keep.X, 0, keep.Z)
	local decay = math.exp(-SETTINGS.Drag * t)
	local terminal = SETTINGS.Rise / SETTINGS.Drag
	local height = terminal * t + (keep.Y - terminal) * (1 - decay) / SETTINGS.Drag
	local climb = terminal + (keep.Y - terminal) * decay
	local offset = level * ((1 - decay) / SETTINGS.Drag) + Vector3.new(0, math.min(height, -SETTINGS.Float), 0)

	return point + offset, level * decay + Vector3.new(0, climb, 0)
end

function Sink.Surfacing(point: Vector3, velocity: Vector3): (number, Vector3, Vector3)
	local t = SURFACING_STEP

	while t < SETTINGS.MaxTime do
		local position, moving = Sink.At(point, velocity, t)

		if moving.Y > 0 and position.Y >= point.Y - SETTINGS.Float - 1e-3 then
			return t, position, Vector3.new(moving.X, 0, moving.Z)
		end

		t += SURFACING_STEP
	end

	local position, moving = Sink.At(point, velocity, SETTINGS.MaxTime)

	return SETTINGS.MaxTime, Vector3.new(position.X, point.Y - SETTINGS.Float, position.Z), Vector3.new(moving.X, 0, moving.Z)
end

local function faded(part: BasePart): { BasePart }
	local list = { part }

	for _, descendant in part:GetDescendants() do
		if descendant:IsA("BasePart") then
			table.insert(list, descendant)
		end
	end

	return list
end

function Sink.Run(pool, part: BasePart, point: Vector3, velocity: Vector3, params: RaycastParams, id: string?, place: (BasePart, Vector3, Vector3) -> CFrame)
	if Stuck.Taken(id) then
		Pool.GiveBack(pool, part)
		return
	end

	local parts = faded(part)
	local surfacing, _, heading = Sink.Surfacing(point, velocity)
	local position = point
	local facing = if velocity.Magnitude > 1e-3 then velocity.Unit else Vector3.new(0, -1, 0)
	local flat = if heading.Magnitude > 1e-3 then heading.Unit else Vector3.new(facing.X, 0, facing.Z)
	local age = 0
	local blocked = false
	local connection: RBXScriptConnection
	local returned = false

	local release: () -> ()

	function release()
		if returned then return end
		returned = true

		Stuck.Let(id, release)
		connection:Disconnect()

		for _, each in parts do
			each.LocalTransparencyModifier = 0
		end

		Pool.GiveBack(pool, part)
	end

	connection = RunService.Heartbeat:Connect(function(delta: number)
		age += delta

		local turn = 1 - math.exp(-SETTINGS.Turn * delta)

		if age < surfacing then
			local target, moving = Sink.At(point, velocity, age)
			local step = target - position
			local hit = if not blocked and step.Magnitude > 1e-4 then workspace:Raycast(position, step, params) else nil

			blocked = blocked or hit ~= nil
			position = if blocked then Vector3.new(position.X, math.max(position.Y, target.Y), position.Z) else target

			if moving.Magnitude > 1e-3 then
				facing = facing:Lerp(moving.Unit, turn)
			end
		else
			position = Vector3.new(position.X, point.Y - SETTINGS.Float, position.Z)
			facing = facing:Lerp(flat, turn)
		end

		if facing.Magnitude > 1e-3 then
			part.CFrame = place(part, position, facing)
		end

		local fade = math.clamp((age - surfacing - SETTINGS.FadeDelay) / SETTINGS.FadeTime, 0, 1)

		for _, each in parts do
			each.LocalTransparencyModifier = fade
		end

		if fade >= 1 then
			release()
		end
	end)

	Stuck.Hold(id, release)
	part.CFrame = place(part, position, facing)
end

return Sink
