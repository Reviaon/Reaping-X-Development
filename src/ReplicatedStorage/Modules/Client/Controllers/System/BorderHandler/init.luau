--[[@
	**BorderHandler**: draws the arena's shell (`BorderService`) as hexagon cells, only where they matter, and stops this client's body at it
	- **Near the player** (`Reveal`): cells round the shell's nearest point fade in from `Far` to `Near` studs away; the nearest are brightest, dimming by `Falloff` out to `Reach`
	- **At rest** (`Glow.Idle`): soft bands of brighter cells rise up the shell, over a faint cell-to-cell shimmer
	- **Strikes** (`Glow.Impact`): the struck cell lights fully, then whole cells light ring by ring outward, flat in the grid. Bodies touching the shell strike it for everyone (`BorderService.Pulse`); projectiles strike it on each client that draws their flight
	- **Breaches** (`Breach`): something passing through the shell (the retrieval helicopter) gives a softer, wider, slower version: the cells round it swell in rather than flash, and a faint ring drifts out
	- **The wall** (`Wall`): this client's character is stopped at the shell the moment it reaches it, and strikes it on this client at once; the server's knockback and its strike for the same touch follow, and that strike isn't shown twice
	- **Cells** come from a pool of two textured quads (outline over fill) on one holder part in `World.Visuals`. The grid is laid on the sphere at the radius the current move started from, so cells scale with the shell while it shrinks and re-tile when the next move starts
]]
local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Jloader = require("@game/ReplicatedStorage/JLoader")
local BorderHandler = Jloader.CreateHandler({ Name = script.Name })

local Border = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Border")

local Cells = require("@self/Cells")
local Config = require("@self/Config")
local Glow = require("@self/Glow")
local Lattice = require("@self/Lattice")
local Types = require("@self/Types")
local Wall = require("@self/Wall")

local player = Players.LocalPlayer
local active: { [number]: Types.Cell } = {}
local started = false
local placedRadius: number? = nil
local placedCentre: Vector3? = nil

local function focus(): Vector3?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then return root.Position end

	local camera = workspace.CurrentCamera
	return camera and camera.Focus.Position
end

local function reveal(gap: number): number
	local settings = Config.Reveal
	return 1 - math.clamp((gap - settings.Near) / (settings.Far - settings.Near), 0, 1)
end

local function nearness(distance: number, reach: number): number
	return (1 - math.clamp(distance / reach, 0, 1)) ^ Config.Reveal.Falloff
end

local function filming(gap: number): number
	local film = Config.Film
	return (1 - math.clamp((gap - film.Near) / (film.Gap - film.Near), 0, 1)) ^ film.Curve
end

local function closeness(distance: number, spacing: number): number
	local film = Config.Film
	local ring = math.floor(distance / spacing + 0.5)
	local outward = 1 - ring / (film.Rings + 1)

	return if outward > 0 then outward ^ film.Taper else 0
end

local function sources(centre: Vector3, radius: number, now: number, spacing: number): { Types.Source }
	local list: { Types.Source } = {}
	local at = focus()

	if at then
		local offset = at - centre
		local gap = radius - offset.Magnitude
		local strength = if Border.Holds(gap) then reveal(gap) else 0

		if strength > 0 and offset.Magnitude > 1e-3 then
			table.insert(list, { Direction = offset.Unit, Reach = Config.Reveal.Reach, Strength = strength, Film = filming(gap) })
		end
	end

	if Config.Film.Others then
		for _, other in Players:GetPlayers() do
			local root = other ~= player and other.Character and other.Character:FindFirstChild("HumanoidRootPart")

			if root and root:IsA("BasePart") then
				local offset = root.Position - centre
				local gap = radius - offset.Magnitude
				local film = if Border.Holds(gap) then filming(gap) else 0

				if film > 0 and offset.Magnitude > 1e-3 then
					table.insert(list, { Direction = offset.Unit, Reach = (Config.Film.Rings + 1.5) * spacing, Strength = 0, Film = film })
				end
			end
		end
	end

	local camera = workspace.CurrentCamera
	local eye = camera and camera.CFrame.Position

	for _, entry in Glow.Live(now) do
		local offset = entry.Position - centre

		if offset.Magnitude > 1e-3 and (not eye or (entry.Position - eye).Magnitude <= Glow.View(entry)) then
			table.insert(list, { Direction = offset.Unit, Reach = Glow.Reach(entry, now, spacing), Strength = 0, Film = 0 })
		end
	end

	return list
end

local function look(shown: number, film: number, middle: Vector3, now: number, spacing: number): (number, number, number)
	local line, idle, sheen = Config.Line, Config.Idle, Config.Film
	local band = if shown > 0 then Glow.Idle(middle, now) else 0
	local struckEdge, struckFill, struck = Glow.Impact(middle, now, spacing)
	local near = film * (1 - sheen.Throb + sheen.Throb * (0.5 + 0.5 * math.sin(now * sheen.Rate)))

	return shown * (line.Edge + idle.Edge * band) + near * sheen.Edge + struckEdge,
		shown * (line.Fill + idle.Fill * band) + near * sheen.Fill + struckFill,
		math.max(shown * idle.Heat * band, near * sheen.Heat, struck)
end

local function step()
	local plan = Border.Plan()
	local centre, radius = Border.At()

	if not plan or not centre or not radius then
		Cells.Clear(active)
		return
	end

	local now = os.clock()
	local frame = Lattice.Frame(centre, radius, math.max(plan.From, 1))
	local spacing = frame.Rise * frame.Radius
	local wanted: { [number]: Types.Look } = {}
	local count = 0

	for _, source in sources(centre, radius, now, spacing) do
		local focusPoint = centre + source.Direction * radius

		Lattice.Near(frame, source.Direction, source.Reach, function(column: number, row: number, middle: Vector3)
			local key = Lattice.Key(frame, column, row)
			local distance = (middle - focusPoint).Magnitude
			local shown = source.Strength * nearness(distance, source.Reach)
			local film = source.Film * closeness(distance, spacing)
			local edge, fill, heat = look(shown, film, middle, now, spacing)
			local entry = wanted[key]

			if entry then
				entry.edge = math.max(entry.edge, edge)
				entry.fill = math.max(entry.fill, fill)
				entry.heat = math.max(entry.heat, heat)
			elseif count < Config.MaxCells and math.max(edge, fill) > Config.Quantum then
				count += 1
				wanted[key] = { column = column, row = row, edge = edge, fill = fill, heat = heat }
			end
		end)
	end

	local moved = placedRadius ~= radius or placedCentre ~= centre
	placedRadius, placedCentre = radius, centre

	for key, cell in active do
		if not wanted[key] then
			Cells.Release(cell)
			active[key] = nil
		end
	end

	for key, entry in wanted do
		local cell = active[key]

		if not cell then
			cell = Cells.Take(key)
			active[key] = cell
		end

		if moved or not cell.Placed then
			Cells.Place(cell, Lattice.Quad(frame, entry.column, entry.row))
		end

		Cells.Paint(cell, entry.edge, entry.fill, entry.heat)
	end
end

function BorderHandler:Load()
	if started then return end
	started = true

	task.spawn(function()
		ContentProvider:PreloadAsync({ Config.Textures.Edge, Config.Textures.Fill })
	end)

	Border.Struck:Connect(function(position: Vector3, cause: string, strength: number)
		Glow.Add(position, strength, if cause == "Breach" then "Breach" else "Impact")
	end)

	task.spawn(function()
		local service = Jloader.GetService("BorderService")

		if service and service.Pulse then
			service.Pulse:Connect(function(position: Vector3, cause: string, strength: number)
				if typeof(position) ~= "Vector3" or Wall.Shown(position) then return end

				Border.Pulse(position, if cause == "Projectile" then "Projectile" else "Body", if typeof(strength) == "number" then strength else 1)
			end)
		end
	end)

	Wall.Follow()
	RunService.RenderStepped:Connect(step)
end

return BorderHandler
