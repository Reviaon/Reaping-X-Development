local Jloader = require("@game/ReplicatedStorage/JLoader")
local Attacks = require("../../../Combat/Attacks")
local Path = require("../../../Path")

local REFRESH = 0.25
local ARRIVE_DISTANCE = 2
local DRIFT_DISTANCE = 6
local CLOSE_FACTOR = 2
local SEARCH_STEP = math.rad(10)
local FEEDING = "IsFeeding"

local function bodyOf(target: Model?): BasePart?
	local body = target and (target:FindFirstChild("Torso") or target:FindFirstChild("HumanoidRootPart"))
	return if body and body:IsA("BasePart") then body else nil
end

local function bearing(from: Vector3, to: Vector3): number
	local offset = to - from
	return math.atan2(offset.Z, offset.X)
end

local function gap(a: number, b: number): number
	return math.abs((a - b + math.pi) % (2 * math.pi) - math.pi)
end

local function claimed(mob, target: Model): { number }
	local angles = {}
	local fight = mob:Fight()
	if not fight then return angles end

	for member in fight.Members do
		local board = member.Blackboard

		if member ~= mob and not member.Dead and board.Gnawing == target and board.GnawAngle then
			table.insert(angles, board.GnawAngle)
		end
	end

	return angles
end

local function claim(mob, target: Model, center: Vector3): number
	local own = bearing(center, mob.Root.Position)
	local taken = claimed(mob, target)
	local least = math.rad(mob.Config.gnaw.gap or 0)
	local best, roomiest = own, -1

	for step = 0, math.floor(math.pi / SEARCH_STEP) do
		for _, sign in { 1, -1 } do
			local angle = own + sign * step * SEARCH_STEP
			local room = math.huge

			for _, other in taken do
				room = math.min(room, gap(angle, other))
			end

			if room >= least then return angle end

			if room > roomiest then
				best, roomiest = angle, room
			end
		end
	end

	return best
end

local function spotOf(mob, data, center: Vector3): Vector3
	local distance = mob.Config.gnaw.distance
	return center + Vector3.new(math.cos(data.Angle), 0, math.sin(data.Angle)) * distance
end

local function stopChewing(mob, data)
	for _, connection in data.Markers or {} do
		connection:Disconnect()
	end

	data.Markers = nil

	if data.Track then
		mob.Animation:Stop(mob.Config.gnaw.animation)
		data.Track = nil
	end

	data.Chewing = false
	mob.Model:SetAttribute(FEEDING, nil)
end

local function bite(mob, data)
	local target = data.Target
	if not target or not Jloader.GlobalFunctions.RagdollService.IsRagdolled(target) then return end

	Jloader.GetService("CombatService"):SceneStrike(target, { Damage = mob.Config.gnaw.damage })
end

local function startChewing(mob, data)
	local gnaw = mob.Config.gnaw
	local track = mob.Animation:PlayAction(gnaw.animation)
	if not track then return end

	data.Chewing = true
	data.Track = track
	mob.Model:SetAttribute(FEEDING, true)

	track.Looped = true
	Attacks.Shot(mob, gnaw.visual)

	data.Markers = {
		track.DidLoop:Connect(function()
			Attacks.Shot(mob, gnaw.visual)
		end),
		track:GetMarkerReachedSignal(gnaw.marker):Connect(function()
			bite(mob, data)
		end),
	}
end

return {
	Enter = function(mob, data)
		data.Target = mob:GetTarget()
		mob.Blackboard.Gnawing = data.Target
		mob.Blackboard.Scatter = nil

		local body = bodyOf(data.Target)

		if body and data.Target then
			data.Angle = claim(mob, data.Target, body.Position)
			mob.Blackboard.GnawAngle = data.Angle
		end
	end,

	Update = function(mob, data)
		local body = bodyOf(data.Target)

		if not body or not data.Angle or data.Target ~= mob:GetTarget() then
			stopChewing(mob, data)
			return
		end

		local gnaw = mob.Config.gnaw
		local point = spotOf(mob, data, body.Position)

		if data.Chewing then
			mob:Face(body.Position)

			if not data.Track.IsPlaying or mob:DistanceTo(point) > DRIFT_DISTANCE then
				stopChewing(mob, data)
			end

			return
		end

		if mob:DistanceTo(point) <= ARRIVE_DISTANCE then
			data.MovedAt = nil
			mob:Stop()
			mob:Face(body.Position)
			startChewing(mob, data)
			return
		end

		if mob:DistanceTo(body.Position) <= gnaw.distance * CLOSE_FACTOR then
			mob:Face(body.Position)
		else
			mob:Unface()
		end

		local now = os.clock()
		if data.MovedAt and now - data.MovedAt < REFRESH then return end

		data.MovedAt = now
		mob:MoveTo(Path.Steer(mob, point) or Path.Round(mob, point), gnaw.speed)
	end,

	Exit = function(mob, data)
		stopChewing(mob, data)
		mob:Stop()
		mob:Unface()

		local target = data.Target
		local blackboard = mob.Blackboard

		if blackboard.Gnawing == target then
			blackboard.Gnawing = nil
			blackboard.GnawAngle = nil
		end

		local alive = target and target.Parent and mob.Services.StatusService:IsAlive(target)

		if alive and not Jloader.GlobalFunctions.RagdollService.IsRagdolled(target) then
			blackboard.Scatter = true
		end
	end,
}
