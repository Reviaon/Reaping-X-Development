local ProjectileService = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Combat/ProjectileService")
local Glass = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Glass")

local Break = require("./Break")
local Config = require("./Config")

local Shots = {}

local function schedule(service, shot, part: BasePart, position: Vector3, at: number)
	local wait = math.max((shot.FiredAt or workspace:GetServerTimeNow()) + at - workspace:GetServerTimeNow(), 0)

	task.delay(wait, function()
		if shot.Consumed or shot.Lodged then return end

		Break.Pane(service, part, position, ProjectileService.VelocityAt(shot, at))
	end)
end

function Shots.Follow(service, shot)
	local intact = Glass.Intact()
	if #intact == 0 then return end

	local panes = RaycastParams.new()
	panes.FilterType = Enum.RaycastFilterType.Include
	panes.FilterDescendantsInstances = intact

	local solid = ProjectileService.Params(shot)
	local floor = workspace.FallenPartsDestroyHeight
	local t = 0

	while t < Config.MaxFlight and ProjectileService.PathAt(shot, t).Y > floor do
		local strike, struck = ProjectileService.Hull(shot, t, t + Config.Step)
		local crossing, crossed = ProjectileService.Border(shot, t, struck)
		local result, stop = ProjectileService.Cast(shot, t, crossed, solid)
		local a, b = ProjectileService.PathAt(shot, t), ProjectileService.PathAt(shot, stop)
		local length = (b - a).Magnitude
		local from = a

		while length > 1e-4 and #intact > 0 do
			local hit = workspace:Raycast(from, b - from, panes)
			if not hit or not hit.Instance:IsA("BasePart") then break end

			local part = hit.Instance :: BasePart
			local share = (hit.Position - a).Magnitude / length

			schedule(service, shot, part, hit.Position, t + (stop - t) * share)

			local index = table.find(intact, part)
			if index then
				table.remove(intact, index)
			end

			panes.FilterDescendantsInstances = intact
			from = hit.Position
		end

		if result or crossing or strike or #intact == 0 then return end

		t += Config.Step
	end
end

return Shots
