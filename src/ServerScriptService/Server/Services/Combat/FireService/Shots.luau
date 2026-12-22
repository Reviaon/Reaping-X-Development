local Fire = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Fire")
local ProjectileService = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Combat/ProjectileService")

local Brush = require("./Brush")
local Config = require("./Config")
local Hearths = require("./Hearths")

local Shots = {}

local function at(shot, seconds: number, act: () -> ())
	local now = workspace:GetServerTimeNow()

	task.delay(math.max((shot.FiredAt or now) + seconds - now, 0), function()
		if not shot.Consumed then
			act()
		end
	end)
end

local function rekindle(shot, cold: { Instance }, a: Vector3, b: Vector3, t: number)
	if not ProjectileService.Burning(shot, t) then return end

	for index = #cold, 1, -1 do
		local source = cold[index]

		if Fire.Crossing({ source }, a, b) then
			table.remove(cold, index)

			at(shot, t, function()
				Hearths.Relight(source)
			end)
		end
	end
end

local function through(a: Vector3, b: Vector3): BasePart?
	local pieces = math.max(math.ceil((b - a).Magnitude / Config.Shots.Apart), 1)

	for index = 1, pieces do
		local plant = Brush.In(a:Lerp(b, index / pieces), Config.Shots.Inner)
		if plant then return plant end
	end

	return nil
end

function Shots.Follow(shot)
	if not shot.LitAt then return end

	local solid = ProjectileService.Params(shot)
	local cold = Fire.Cold()
	local floor = workspace.FallenPartsDestroyHeight
	local from = ProjectileService.PathAt(shot, 0)
	local t, passed = 0, false

	while t < Config.Shots.Longest and ProjectileService.PathAt(shot, t).Y > floor do
		local strike, struck = ProjectileService.Hull(shot, t, t + Config.Shots.Step)
		local crossing, crossed = ProjectileService.Border(shot, t, struck)
		local result, stop = ProjectileService.Cast(shot, t, crossed, solid)

		local a, b = ProjectileService.PathAt(shot, t), ProjectileService.PathAt(shot, stop)

		rekindle(shot, cold, a, b, t)

		if not passed and (b - from).Magnitude > Config.Shots.Clear and ProjectileService.Burning(shot, stop) then
			local plant = through(a, b)

			if plant then
				passed = true

				at(shot, stop, function()
					Brush.Light(plant, shot.Shooter)
				end)
			end
		end

		if result then
			if ProjectileService.Burning(shot, stop) then
				at(shot, stop, function()
					Brush.At(result.Position, shot.Shooter)
				end)
			end

			return
		end

		if crossing or strike then return end

		t += Config.Shots.Step
	end
end

return Shots
