--[[@
	**Creep**: closing in on a target that hasn't noticed (`Combat/Creep` says for how long)
	- **From behind:** each packmate takes its own bearing round the target, counted out from behind their view, and curves toward it as it closes in
	- **Looked at,** it stops where it is and stares back, turning its head and not its body unless they are well off to one side
]]
local Creep = require("../../../Combat/Creep")
local Gaze = require("../../../Body/Gaze")
local Path = require("../../../Path")

local REFRESH = 0.25
local BEND = math.rad(38)
local STEP = 14
local INSIDE = 0.8
local ASIDE = math.cos(math.rad(60))

local function placeOf(mob): number
	if not mob.Team then return 0 end

	local place = 0

	for other in mob.Team.Members do
		if other ~= mob and not other.Dead and other.Target == mob.Target and other.Serial < mob.Serial then
			place += 1
		end
	end

	return if place % 2 == 1 then (place + 1) / 2 else -place / 2
end

local function aside(mob, point: Vector3): boolean
	local offset = point - mob.Root.Position
	local flat = Vector3.new(offset.X, 0, offset.Z)

	return flat.Magnitude > 1e-3 and mob.Root.CFrame.LookVector:Dot(flat.Unit) < ASIDE
end

local function turn(from: number, to: number): number
	return (to - from + math.pi) % (math.pi * 2) - math.pi
end

return {
	Travels = true,
	Low = true,

	Enter = function(mob, data)
		data.MovedAt = nil
		data.Place = placeOf(mob)
		Path.Drop(mob)
	end,

	Update = function(mob, data)
		local target = mob:GetTarget()
		local root = mob:TargetRoot()
		if not target or not root then return end

		Gaze.At(mob, root.Position)

		if Creep.Held(mob, target) then
			data.MovedAt = nil
			mob.Growling = true
			mob:Stop()

			if not mob.Config.bend or aside(mob, root.Position) then
				mob:Face(root.Position)
			end

			return
		end

		mob:Unface()

		local now = os.clock()
		if data.MovedAt and now - data.MovedAt < REFRESH then return end
		data.MovedAt = now

		local settings = mob.Config.creep
		local offset = mob.Root.Position - root.Position
		local view = Creep.View(target) or root.CFrame.LookVector
		local bearing = math.atan2(offset.Z, offset.X)
		local wanted = math.atan2(-view.Z, -view.X) + math.rad(settings.spread) * data.Place
		local angle = bearing + math.clamp(turn(bearing, wanted), -BEND, BEND)
		local distance = math.max(settings.strike * INSIDE, mob:DistanceTo(root.Position) - STEP)
		local goal = root.Position + Vector3.new(math.cos(angle), 0, math.sin(angle)) * distance

		mob:MoveTo(Path.Steer(mob, goal) or Path.Round(mob, goal), settings.speed)
	end,

	Exit = function(mob)
		mob:Stop()
		mob:Unface()
		Path.Drop(mob)
	end,
}
