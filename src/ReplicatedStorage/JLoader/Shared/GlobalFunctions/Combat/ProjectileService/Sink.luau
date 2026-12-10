local RunService = game:GetService("RunService")

local Water = require("../../World/Water")
local Ripples = require("../../World/Ripples")
local Config = require("./Config")
local Stuck = require("./Stuck")
local Types = require("./Types")

local Sink = {}

local SETTINGS: Types.Sink = Config.Water

function Sink.Entry(a: Vector3, b: Vector3): (Vector3?, number, BasePart?)
	local best: Vector3?, bestShare, bestPart = nil, 1, nil

	for _, part in Water.Parts() do
		local top = Water.Top(part)
		if not top then continue end

		local over = (a - top.Centre):Dot(top.Normal)
		local under = (b - top.Centre):Dot(top.Normal)
		if over < 0 or under >= 0 then continue end

		local share = over / (over - under)
		if best and share >= bestShare then continue end

		local point = a:Lerp(b, share)

		if Water.At(point - top.Normal * SETTINGS.Probe, 0) then
			best, bestShare, bestPart = point, share, part
		end
	end

	return best, bestShare, bestPart
end

local function spray(info: { [string]: any })
	require("@game/ReplicatedStorage/Modules/Effects/Movement/WaterSplash")(info)
end

local function droplets(info: { [string]: any })
	require("@game/ReplicatedStorage/Modules/Effects/Movement/DiveSplash")(info)
end

function Sink.Splash(point: Vector3, velocity: Vector3)
	if not RunService:IsClient() then return end

	local splash = SETTINGS.Splash
	local ripple = SETTINGS.Ripple
	local travel = Vector3.new(velocity.X, 0, velocity.Z)

	Ripples.Emit(ripple.Kind, point, travel, { Scale = ripple.Scale })

	task.spawn(spray, { Position = point, Ripple = "", Size = splash.Size, Volume = splash.Volume, Pitch = splash.Pitch })
	task.spawn(droplets, { Position = point, Scale = splash.DropletScale, Carry = travel * splash.Carry })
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
		Stuck.GiveBack(pool, part)
		return
	end

	local parts = faded(part)
	local sinking = Vector3.new(0, -SETTINGS.SinkSpeed, 0)
	local position = point
	local moving = velocity * SETTINGS.Keep
	local facing = if velocity.Magnitude > 1e-3 then velocity.Unit else Vector3.new(0, -1, 0)
	local age = 0
	local settled = false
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

		Stuck.GiveBack(pool, part)
	end

	connection = RunService.Heartbeat:Connect(function(delta: number)
		age += delta

		if not settled then
			local after = sinking + (moving - sinking) * math.exp(-SETTINGS.Drag * delta)
			local step = (moving + after) * (delta / 2)
			local hit = if step.Magnitude > 1e-4 then workspace:Raycast(position, step, params) else nil

			moving = after
			position = if hit then hit.Position else position + step
			settled = hit ~= nil

			if moving.Magnitude > 1e-3 then
				facing = facing:Lerp(moving.Unit, 1 - math.exp(-SETTINGS.Turn * delta))
			end

			part.CFrame = place(part, position, facing)
		end

		local fade = math.clamp((age - SETTINGS.FadeDelay) / SETTINGS.FadeTime, 0, 1)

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
