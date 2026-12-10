local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Jloader = require("@game/ReplicatedStorage/JLoader")
local Config = require("@self/Config")

type Droplet = { Part: BasePart, Position: Vector3, Velocity: Vector3, Done: boolean? }

type Splash = {
	Folder: Folder,
	Droplets: { Droplet },
	Surface: BasePart?,
	Local: CFrame,
	Scale: number,
	Age: number,
	Life: number,
}

local active: { Splash } = {}
local moved: { BasePart } = {}
local moves: { CFrame } = {}
local connection: RBXScriptConnection? = nil
local rng = Random.new()

local cached: BasePart? = nil

local function droplet(): BasePart?
	if cached then return cached end

	local found: Instance? = ReplicatedStorage

	for _, segment in Config.Droplet do
		found = found and found:WaitForChild(segment, Config.DropletTimeout)
	end

	cached = if found and found:IsA("BasePart") then found else nil

	return cached
end

local function step(delta: number)
	local count = 0

	for index = #active, 1, -1 do
		local splash = active[index]
		splash.Age += delta

		if splash.Age >= splash.Life then
			table.remove(active, index)
			splash.Folder:Destroy()
			continue
		end

		local frame = if splash.Surface then splash.Surface.CFrame * splash.Local else splash.Local
		local fall = Vector3.new(0, -Config.DropletGravity * delta, 0)
		local level = frame.Position.Y

		for _, drop in splash.Droplets do
			if drop.Done then continue end

			drop.Velocity += fall
			drop.Position += drop.Velocity * delta

			if drop.Position.Y < level and drop.Velocity.Y < 0 then
				drop.Done = true
				drop.Part.Transparency = 1

				if Config.Ripple ~= "" and rng:NextNumber() < Config.RippleChance then
					Jloader.GlobalFunctions.Ripples.Emit(Config.Ripple, Vector3.new(drop.Position.X, level, drop.Position.Z), nil, {
						Scale = rng:NextNumber(Config.RippleScale.Min, Config.RippleScale.Max),
					})
				end
			else
				count += 1
				moved[count] = drop.Part
				moves[count] = CFrame.new(drop.Position)
			end
		end
	end

	for index = count + 1, #moved do
		moved[index] = nil
		moves[index] = nil
	end

	if count > 0 then
		workspace:BulkMoveTo(moved, moves, Enum.BulkMoveMode.FireCFrameChanged)
	end

	if #active == 0 and connection then
		connection:Disconnect()
		connection = nil
	end
end

return function(info)
	local position = if type(info) == "table" then info.Position else nil
	local camera = workspace.CurrentCamera

	if typeof(position) ~= "Vector3" or not camera then return end
	if (position - camera.CFrame.Position).Magnitude > Config.Range then return end

	local scale = math.clamp(tonumber(info.Scale) or 1, Config.Scale.Min, Config.Scale.Max)
	local carry = if typeof(info.Carry) == "Vector3" then info.Carry * Vector3.new(1, 0, 1) else Vector3.zero
	local surface: BasePart? = nil
	local at = CFrame.new(position)

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = Jloader.GlobalFunctions.Water.Parts()

	local hit = workspace:Raycast(position + Vector3.new(0, 4, 0), Vector3.new(0, -8, 0), params)

	if hit then
		surface = hit.Instance :: BasePart
		at = CFrame.new(hit.Position)
	end

	local holder = Instance.new("Folder")
	holder.Name = "DiveSplash"

	local droplets = {}
	local template = if Config.Droplets > 0 then droplet() else nil

	if template then
		for _ = 1, Config.Droplets do
			local bearing = rng:NextNumber() * math.pi * 2
			local out = Vector3.new(math.cos(bearing), 0, math.sin(bearing))

			local part = template:Clone()
			part.Anchored = true
			part.CanCollide = false
			part.CanQuery = false
			part.CanTouch = false
			part.CastShadow = false
			part.Size = template.Size * rng:NextNumber(Config.DropletSize.Min, Config.DropletSize.Max) * scale
			part.CFrame = at
			part.Parent = holder

			table.insert(droplets, {
				Part = part,
				Position = at.Position + out * (Config.DropletReach * scale * rng:NextNumber()),
				Velocity = (Vector3.new(0, rng:NextNumber(Config.DropletSpeed.Min, Config.DropletSpeed.Max), 0)
					+ out * rng:NextNumber(Config.DropletSpread.Min, Config.DropletSpread.Max)) * math.sqrt(scale) + carry,
			})
		end
	end

	holder.Parent = camera

	table.insert(active, {
		Folder = holder,
		Droplets = droplets,
		Surface = surface,
		Local = if surface then surface.CFrame:ToObjectSpace(at) else at,
		Scale = scale,
		Age = 0,
		Life = Config.DropletLife,
	})

	if not connection then
		connection = RunService.RenderStepped:Connect(step)
	end
end
