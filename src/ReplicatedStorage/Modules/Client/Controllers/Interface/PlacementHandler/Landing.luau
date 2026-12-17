local RunService = game:GetService("RunService")

local PlacementRules = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/PlacementRules")

local Config = require("./Config")

local Landing = {}

local TAU = math.pi * 2

local function shaken(rest: CFrame, into: number): CFrame
	local landing = Config.Landing
	local fade = (1 - into / landing.Shake) ^ 2
	local phase = into * landing.Rate * TAU
	local shift = Vector3.new(math.sin(phase), 0, math.cos(phase * 1.3)) * landing.Shift * fade
	local rock = CFrame.Angles(math.sin(phase * 1.1) * landing.Tilt * fade, 0, math.cos(phase * 0.9) * landing.Tilt * fade)

	return (rest + shift) * rock
end

local function pose(rest: CFrame, elapsed: number): CFrame?
	local landing = Config.Landing

	if elapsed < landing.Fall then
		local drop = 1 - (math.max(elapsed, 0) / landing.Fall) ^ 2
		return rest + Vector3.yAxis * landing.Height * drop
	end

	local into = elapsed - landing.Fall
	if into < landing.Shake then return shaken(rest, into) end

	return nil
end

local function play(model: Instance)
	if not model:IsA("Model") then return end

	local placedAt = model:GetAttribute(PlacementRules.Config.PlacedAt)
	if typeof(placedAt) ~= "number" then return end

	local landing = Config.Landing
	if workspace:GetServerTimeNow() - placedAt >= landing.Fall + landing.Shake then return end

	local rest = model:GetPivot()
	local solid: { BasePart } = {}

	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") and part.CanCollide then
			part.CanCollide = false
			table.insert(solid, part)
		end
	end

	local connection: RBXScriptConnection? = nil

	local function finish()
		if connection then
			connection:Disconnect()
		end

		if not model.Parent then return end

		model:PivotTo(rest)

		for _, part in solid do
			part.CanCollide = true
		end
	end

	local function step()
		if not model.Parent then
			finish()
			return
		end

		local at = pose(rest, workspace:GetServerTimeNow() - placedAt)

		if at then
			model:PivotTo(at)
		else
			finish()
		end
	end

	connection = RunService.RenderStepped:Connect(step)
	step()
end

local function watch(folder: Instance)
	folder.ChildAdded:Connect(play)

	for _, child in folder:GetChildren() do
		task.spawn(play, child)
	end
end

function Landing.Follow()
	local path = PlacementRules.Config.Folder
	local parent: Instance = workspace

	for index = 1, #path - 1 do
		parent = parent:WaitForChild(path[index])
	end

	local name = path[#path]
	local existing = parent:FindFirstChild(name)

	if existing then
		watch(existing)
	end

	parent.ChildAdded:Connect(function(child: Instance)
		if child.Name == name then
			watch(child)
		end
	end)
end

return Landing
