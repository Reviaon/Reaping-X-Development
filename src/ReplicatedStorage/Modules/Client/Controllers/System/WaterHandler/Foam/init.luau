local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Jloader = require(ReplicatedStorage:WaitForChild("JLoader"))

local Config = require("./Config")
local Types = require("./Types")
local Ring = require("@self/Ring")
local Shape = require("@self/Shape")

local Foam = {}

type Found = { Key: BasePart, Surface: Types.Surface, Distance: number }

local surfaces: { [BasePart]: Types.Surface } = {}
local rings: { [BasePart]: Types.Ring } = {}
local list: { Types.Ring } = {}
local accepted: { [BasePart]: boolean } = setmetatable({}, { __mode = "k" }) :: any
local refused: { [BasePart]: Types.Refusal } = setmetatable({}, { __mode = "k" }) :: any
local overlap = OverlapParams.new()
local objects = 0
local cursor = 0
local owed = 0
local clock = 0
local scanOwed = 0
local reachNow = 0
local limit = 0

overlap.FilterType = Enum.RaycastFilterType.Exclude
overlap.MaxParts = Config.Foam.MaxFound

local function focus(): Vector3?
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then return root.Position end

	local camera = workspace.CurrentCamera

	return if camera then camera.CFrame.Position else nil
end

local function exclude()
	local skip: { Instance } = {}

	for part, surface in surfaces do
		table.insert(skip, part)

		if surface.Host then
			table.insert(skip, surface.Host)
		end
	end

	overlap.FilterDescendantsInstances = skip
end

local function accepts(part: BasePart): boolean
	local known = accepted[part]
	if known ~= nil then return known end

	local settings = Config.Foam
	local ok = part ~= workspace.Terrain
		and part.Anchored
		and (part.CanCollide or not settings.Solid)
		and part.Transparency < settings.Hidden
		and not surfaces[part]

	if ok then
		local model = part:FindFirstAncestorOfClass("Model")
		ok = not (model and model:FindFirstChildOfClass("Humanoid"))
	end

	accepted[part] = ok

	return ok
end

local function add(part: Instance)
	local surface = Shape.Surface(part)
	if not surface then return end

	surfaces[surface.Part] = surface
	exclude()
end

local function drop(key: BasePart, ring: Types.Ring)
	Ring.Release(ring)
	rings[key] = nil
	objects -= 1
end

local function remove(part: Instance)
	local surface = if part:IsA("BasePart") then surfaces[part] else nil
	if not surface then return end

	for key, ring in rings do
		if ring.Surface == surface then
			drop(key, ring)
		end
	end

	if surface.Host then
		surface.Host:Destroy()
	end

	surfaces[surface.Part] = nil
	exclude()
end

local function lay(key: BasePart, surface: Types.Surface, at: Vector3): boolean
	local ring = Ring.Build(key, surface, at, reachNow, limit)

	if ring then
		rings[key] = ring
		refused[key] = nil
		objects += 1

		return true
	end

	refused[key] = { At = at, Time = clock }

	return false
end

local function due(key: BasePart, at: Vector3, relay: number): boolean
	local no = refused[key]
	if not no then return true end

	local moved = at - no.At

	return moved:Dot(moved) > relay or clock - no.Time >= Config.Foam.Retry
end

local function prune(at: Vector3, far: number, relay: number)
	local again: { Types.Ring } = {}

	for key, ring in rings do
		local moved = at - ring.From

		if not key:IsDescendantOf(workspace) or Shape.Distance(ring.Box[1], ring.Box[2], at) > far then
			drop(key, ring)
		elseif ring.Partial and moved:Dot(moved) > relay then
			table.insert(again, ring)
		end
	end

	for _, old in again do
		drop(old.Key, old)
		lay(old.Key, old.Surface, at)
	end
end

local function gather(at: Vector3, relay: number): { Found }
	local settings = Config.Foam
	local seen: { [BasePart]: boolean } = {}
	local found: { Found } = {}

	for part, surface in surfaces do
		local y = Shape.At(surface, at.X, at.Z)

		if math.abs(y - at.Y) <= reachNow then
			local box = CFrame.new(at.X, y + settings.Probe, at.Z)
			local size = Vector3.new(reachNow * 2, settings.Depth, reachNow * 2)

			for _, hit in workspace:GetPartBoundsInBox(box, size, overlap) do
				if not rings[hit] and not seen[hit] and due(hit, at, relay) and accepts(hit) then
					local distance = Shape.Distance(hit.CFrame, hit.Size, at)

					if distance <= reachNow * reachNow then
						seen[hit] = true
						table.insert(found, { Key = hit, Surface = surface, Distance = distance })
					end
				end
			end
		end
	end

	table.sort(found, function(a, b)
		return a.Distance < b.Distance
	end)

	return found
end

local function scan()
	local settings = Config.Foam
	local at = focus()
	if not at then return end

	local Detail = Jloader.GlobalFunctions.Detail
	reachNow = settings.Reach * Detail.Lerp(settings.Least, 1)
	limit = Detail.Count(settings.MaxBeams, settings.Least, 1)

	local relay = (reachNow * settings.Relay) ^ 2

	Shape.Spent = 0
	prune(at, (reachNow + settings.Slack) ^ 2, relay)

	if objects >= settings.MaxObjects or Ring.Beams >= limit then return end

	local built = 0

	for _, entry in gather(at, relay) do
		local full = objects >= settings.MaxObjects or Ring.Beams >= limit
		if built >= settings.Builds or full or Shape.Spent >= settings.Rays then break end

		if lay(entry.Key, entry.Surface, at) then
			built += 1
		end
	end
end

local function breathe(delta: number)
	local settings = Config.Foam
	local total = #list
	if settings.Swell <= 0 or total == 0 then return end

	owed = math.min(owed + total * settings.Rate * delta, total)

	local wave = clock * math.pi * 2 / math.max(settings.Period, 1e-3)

	while owed >= 1 do
		owed -= 1
		cursor = cursor % total + 1

		local ring = list[cursor]
		local base = wave + ring.Phase

		local live = ring.Live

		for slot, attachment in ring.Attachments do
			local width = ring.Widths[slot] * (1 + settings.Swell * math.sin(base - ring.Phases[slot]))

			live[slot] = width
			attachment.Position = ring.Edges[slot] - ring.Across[slot] * (width / 2)
		end

		for _, piece in ring.Beams do
			piece.Beam.Width0 = live[piece.From]
			piece.Beam.Width1 = live[piece.To]
		end
	end
end

local function step(delta: number)
	debug.profilebegin("WaterFoam")

	clock += delta
	scanOwed -= delta

	if scanOwed <= 0 then
		scanOwed = Config.Foam.Scan
		scan()
		table.clear(list)

		local at = focus()
		local near = Config.Foam.SwellReach ^ 2

		for _, ring in rings do
			if at and Shape.Distance(ring.Box[1], ring.Box[2], at) <= near then
				table.insert(list, ring)
			end
		end
	end

	breathe(delta)

	debug.profileend()
end

function Foam.Run()
	if not Config.Foam.Enabled then return end

	CollectionService:GetInstanceAddedSignal(Config.Tag):Connect(add)
	CollectionService:GetInstanceRemovedSignal(Config.Tag):Connect(remove)

	for _, part in CollectionService:GetTagged(Config.Tag) do
		add(part)
	end

	RunService.Heartbeat:Connect(step)
end

return Foam
