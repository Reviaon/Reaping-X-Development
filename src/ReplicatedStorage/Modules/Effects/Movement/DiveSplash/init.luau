local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Jloader = require("@game/ReplicatedStorage/JLoader")
local Config = require("@self/Config")

type Droplet = { Part: BasePart, Position: Vector3, Velocity: Vector3, Done: boolean? }

type Splash = {
	Folder: Folder,
	Parts: { BasePart },
	Meshes: { SpecialMesh },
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
local spokes: { { Turn: CFrame, Out: Vector3 } } = {}
local chord = 2 * math.tan(math.pi / Config.Segments)

for index = 1, Config.Segments do
	local angle = (index - 1) / Config.Segments * math.pi * 2

	spokes[index] = {
		Turn = CFrame.Angles(0, math.pi * 0.5 - angle, 0),
		Out = Vector3.new(math.cos(angle), 0, math.sin(angle)),
	}
end

local function plain(parent: Instance): Part
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Locked = true
	part.Parent = parent
	return part
end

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
		local reach = Config.Radius.Max * splash.Scale
		local from = Config.Radius.Min * splash.Scale

		for ring = 0, Config.Rings - 1 do
			local alpha = (splash.Age - ring * Config.RingDelay) / Config.RingTime
			local first = ring * #spokes

			if alpha >= 1 then
				if splash.Parts[first + 1].Transparency < 1 then
					for spoke = 1, #spokes do
						splash.Parts[first + spoke].Transparency = 1
					end
				end
			elseif alpha > 0 then
				local radius = from + (reach - from) * (1 - (1 - alpha) ^ 2)
				local width = Config.Width + (Config.WidthEnd - Config.Width) * alpha
				local size = Vector3.new((radius + width * 0.5) * chord, Config.Height, width)
				local transparency = Config.Transparency + (1 - Config.Transparency) * alpha

				for spoke = 1, #spokes do
					local part = splash.Parts[first + spoke]
					local turn = spokes[spoke]

					splash.Meshes[first + spoke].Scale = size
					part.Transparency = transparency

					count += 1
					moved[count] = part
					moves[count] = frame * (turn.Turn + turn.Out * radius)
				end
			end

			reach *= Config.RingShrink
		end

		local fall = Vector3.new(0, -Config.DropletGravity * delta, 0)
		local level = frame.Position.Y

		for _, drop in splash.Droplets do
			if drop.Done then continue end

			drop.Velocity += fall
			drop.Position += drop.Velocity * delta

			if drop.Position.Y < level and drop.Velocity.Y < 0 then
				drop.Done = true
				drop.Part.Transparency = 1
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
	local surface: BasePart? = nil
	local at = CFrame.new(position + Vector3.new(0, Config.Height * 0.5, 0))

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = Jloader.GlobalFunctions.Water.Parts()

	local hit = workspace:Raycast(position + Vector3.new(0, 4, 0), Vector3.new(0, -8, 0), params)

	if hit then
		surface = hit.Instance :: BasePart
		at = CFrame.new(hit.Position + Vector3.new(0, Config.Height * 0.5, 0))
	end

	local holder = Instance.new("Folder")
	holder.Name = "DiveSplash"

	local parts, meshes = {}, {}

	for index = 1, Config.Rings * #spokes do
		local part = plain(holder)
		part.Size = Vector3.one
		part.Color = Config.Color
		part.Material = Config.Material
		part.Transparency = 1

		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Brick
		mesh.Parent = part

		parts[index] = part
		meshes[index] = mesh
	end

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
				Position = at.Position + out * (Config.Radius.Min * scale * rng:NextNumber()),
				Velocity = (Vector3.new(0, rng:NextNumber(Config.DropletSpeed.Min, Config.DropletSpeed.Max), 0)
					+ out * rng:NextNumber(Config.DropletSpread.Min, Config.DropletSpread.Max)) * math.sqrt(scale),
			})
		end
	end

	holder.Parent = camera

	table.insert(active, {
		Folder = holder,
		Parts = parts,
		Meshes = meshes,
		Droplets = droplets,
		Surface = surface,
		Local = if surface then surface.CFrame:ToObjectSpace(at) else at,
		Scale = scale,
		Age = 0,
		Life = math.max(Config.RingTime + (Config.Rings - 1) * Config.RingDelay, Config.DropletLife),
	})

	if not connection then
		connection = RunService.RenderStepped:Connect(step)
	end
end
