local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Jloader = require(ReplicatedStorage:WaitForChild("JLoader"))

local Config = require("./Config")
local Slots = require("./Slots")
local Types = require("./Types")

local Rain = {}

type Kind = { Pool: Types.Pool, Weight: number, Length: number, Life: number }
type Splash = { Pool: Types.Pool, Chance: number, Count: number }
type Landing = { At: number, Position: Vector3, Normal: Vector3, Wet: boolean }

local settings: Types.RainSettings = Config.Rain
local host: BasePart? = nil
local kinds: { Kind } = {}
local splashes: { Splash } = {}
local landings: { Landing } = {}
local weight = 0
local credit = 0
local fall = Vector3.new(0, -1, 0)
local rays = RaycastParams.new()
local waterRays = RaycastParams.new()
local waters: { Instance } = {}
local watching: { RBXScriptConnection } = {}

local function find(root: Instance, path: { string }): Instance?
	local found: Instance? = root

	for _, segment in path do
		found = found and found:FindFirstChild(segment)
	end

	return found
end

local function focus(): (Vector3?, number)
	local camera = workspace.CurrentCamera
	local eye = camera and camera.CFrame.Position
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")

	if not root or not root:IsA("BasePart") then
		return eye, settings.Radius
	end

	local run = root.AssemblyLinearVelocity
	local body = root.Position + Vector3.new(run.X, 0, run.Z) * settings.Lead
	if not eye then return body, settings.Radius end

	local apart = Vector3.new(eye.X - body.X, 0, eye.Z - body.Z)
	local gap = math.min(apart.Magnitude / 2, settings.Reach)
	local middle = if gap > 0.01 then body + apart.Unit * gap else body

	return Vector3.new(middle.X, math.max(eye.Y, body.Y), middle.Z), settings.Radius + gap
end

local function track()
	table.clear(waters)

	for _, part in CollectionService:GetTagged(Config.WaterTag) do
		if part:IsA("BasePart") and part:IsDescendantOf(workspace) then
			table.insert(waters, part)
		end
	end

	waterRays.FilterDescendantsInstances = waters
end

local function land(origin: Vector3, direction: Vector3): RaycastResult?
	local hit = workspace:Raycast(origin, direction, rays)
	if #waters == 0 then return hit end

	local wet = workspace:Raycast(origin, direction, waterRays)

	return if wet and (not hit or wet.Distance < hit.Distance) then wet else hit
end

local function pick(): Kind
	local roll = math.random() * weight

	for _, kind in kinds do
		roll -= kind.Weight
		if roll <= 0 then return kind end
	end

	return kinds[#kinds]
end

local function drop(center: Vector3, radius: number, frame: any, now: number): boolean
	local angle = math.random() * math.pi * 2
	local reach = radius * math.sqrt(math.random())
	local x, z = center.X + math.cos(angle) * reach, center.Z + math.sin(angle) * reach

	if reach > settings.Near and not Jloader.GlobalFunctions.View.Sees(frame, x, z) then return true end

	local kind = pick()
	if not Slots.Free(kind.Pool) then return false end

	local down = math.max(-fall.Y, 0.1)
	local top = Vector3.new(x, center.Y, z) - fall * (settings.Ceiling / down)
	local hit = land(top, fall * ((settings.Ceiling + settings.Depth) / down))
	if not hit then return true end

	local slot = Slots.Take(kind.Pool) :: number

	kind.Pool.Points[slot].WorldCFrame = Slots.Upright(hit.Position - fall * kind.Length, -fall)
	kind.Pool.Emitters[slot]:Emit(1)

	table.insert(landings, { At = now + kind.Life, Position = hit.Position, Normal = hit.Normal, Wet = Jloader.GlobalFunctions.Water.Is(hit.Instance) })

	return true
end

local function splash(landing: Landing): boolean
	for _, entry in splashes do
		local chance = entry.Chance * settings.Splash
		entry.Count = math.floor(chance) + (if math.random() < chance % 1 then 1 else 0)

		if entry.Count > 0 and not Slots.Free(entry.Pool) then return false end
	end

	local at = Slots.Upright(landing.Position + landing.Normal * settings.Lift, landing.Normal)

	if landing.Wet and settings.Ripple ~= "" and math.random() < settings.RippleChance then
		local scale = settings.RippleScale.Min + math.random() * (settings.RippleScale.Max - settings.RippleScale.Min)
		Jloader.GlobalFunctions.Ripples.Emit(settings.Ripple, landing.Position, nil, { Scale = scale })
	end

	for _, entry in splashes do
		if entry.Count > 0 then
			local slot = Slots.Take(entry.Pool) :: number

			entry.Pool.Points[slot].WorldCFrame = at
			entry.Pool.Emitters[slot]:Emit(entry.Count)
		end
	end

	return true
end

function Rain.Start(given: { [string]: any }): boolean
	local merged = table.clone(Config.Rain) :: any

	for key, value in given do
		merged[key] = value
	end

	settings = merged

	local kits = find(ReplicatedStorage, Config.Kits)
	local kit = kits and kits:FindFirstChild(settings.Kit)
	local folder = find(workspace, Config.Folder)

	if not kit or not folder then
		warn(`[WeatherHandler] No rain kit "{settings.Kit}" under {table.concat(Config.Kits, ".")}, or no {table.concat(Config.Folder, ".")}`)
		return false
	end

	local part = Instance.new("Part")
	part.Name = `Rain_{settings.Kit}`
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Transparency = 1
	part.Size = Vector3.one
	part.CFrame = CFrame.identity

	local dropTemplates = Slots.Templates(kit:FindFirstChild("Drops"))
	local splashTemplates = Slots.Templates(kit:FindFirstChild("Splash"))

	table.clear(kinds)
	table.clear(splashes)
	table.clear(landings)
	weight, credit = 0, 0

	for _, emitter in dropTemplates do
		weight += emitter.Rate
	end

	for _, emitter in dropTemplates do
		local share = emitter.Rate / math.max(weight, 1)
		local pool = Slots.Build(part, emitter, Slots.Share(settings.Slots, share), true)

		table.insert(kinds, { Pool = pool, Weight = emitter.Rate, Length = emitter.Speed.Min * emitter.Lifetime.Min, Life = emitter.Lifetime.Min })
	end

	for _, emitter in splashTemplates do
		local chance = emitter.Rate / math.max(weight, 1)
		local pool = Slots.Build(part, emitter, Slots.Share(settings.Slots, chance * settings.Splash), false)

		table.insert(splashes, { Pool = pool, Chance = chance, Count = 0 })
	end

	local lean = kit:GetAttribute("Fall")
	fall = if typeof(lean) == "Vector3" and lean.Magnitude > 0 then lean.Unit else Vector3.new(0, -1, 0)

	local include: { Instance } = { workspace.Terrain }
	local shelter = find(workspace, Config.Shelter)

	if shelter then
		table.insert(include, shelter)
	end

	rays = RaycastParams.new()
	rays.FilterType = Enum.RaycastFilterType.Include
	rays.FilterDescendantsInstances = include
	rays.RespectCanCollide = settings.Solid

	waterRays = RaycastParams.new()
	waterRays.FilterType = Enum.RaycastFilterType.Include
	waterRays.RespectCanCollide = false

	table.insert(watching, CollectionService:GetInstanceAddedSignal(Config.WaterTag):Connect(track))
	table.insert(watching, CollectionService:GetInstanceRemovedSignal(Config.WaterTag):Connect(track))
	track()

	part.Parent = folder
	host = part

	return #kinds > 0
end

function Rain.Step(deltaTime: number, level: number)
	local now = os.clock()
	local index = 1

	for _, kind in kinds do
		Slots.Reset(kind.Pool)
	end

	for _, entry in splashes do
		Slots.Reset(entry.Pool)
	end

	while index <= #landings do
		local landing = landings[index]

		if landing.At <= now and splash(landing) then
			landings[index] = landings[#landings]
			landings[#landings] = nil
		else
			index += 1
		end
	end

	if level <= 0 or #kinds == 0 then
		credit = 0
		return
	end

	local center, radius = focus()
	if not center then return end

	local area = (radius / settings.Radius) ^ 2
	credit = math.min(credit + settings.Rate * area * level * Jloader.GlobalFunctions.Detail.Lerp(settings.Least, 1) * deltaTime, settings.Slots * 4)

	local frame = Jloader.GlobalFunctions.View.Frame()

	while credit >= 1 and drop(center, radius, frame, now) do
		credit -= 1
	end
end

function Rain.Idle(): boolean
	return #landings == 0
end

function Rain.Stop()
	local part = host
	host = nil
	table.clear(kinds)
	table.clear(splashes)
	table.clear(landings)
	table.clear(waters)

	for _, connection in watching do
		connection:Disconnect()
	end

	table.clear(watching)

	if part then
		task.delay(Config.Linger, part.Destroy, part)
	end
end

return Rain
