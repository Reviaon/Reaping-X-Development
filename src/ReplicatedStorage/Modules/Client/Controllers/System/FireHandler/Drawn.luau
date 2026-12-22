local Fire = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Fire")
local Flames = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Effects/Flames")
local SoundService = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Effects/SoundService")

local Config = require("./Config")
local Types = require("./Types")

local Drawn = {}

local shown: { [Instance]: Types.Drawn } = {}

local function visuals(): Instance
	local world = workspace:FindFirstChild("World")
	return world and world:FindFirstChild("Visuals") or workspace
end

local function nearest(): { [Instance]: boolean }
	local eye = workspace.CurrentCamera.CFrame.Position
	local far: { [Instance]: number } = {}
	local found: { Instance } = {}

	for _, source in Fire.Sources() do
		if not Fire.Kind(source) then continue end

		local distance = (Fire.Middle(source) - eye).Magnitude

		if distance <= Config.Drawn.Range then
			far[source] = distance
			table.insert(found, source)
		end
	end

	table.sort(found, function(a, b)
		return far[a] < far[b]
	end)

	local chosen: { [Instance]: boolean } = {}

	for index = 1, math.min(#found, Config.Drawn.Most) do
		chosen[found[index]] = true
	end

	return chosen
end

local function fitted(plant: BasePart, fit: Types.Fit): (CFrame, Vector3)
	local size = plant.Size
	local box = Vector3.new(size.X * fit.Share, math.max(size.Y * fit.Height, 0.5), size.Z * fit.Share)

	return plant.CFrame * CFrame.new(0, box.Y / 2 - size.Y / 2, 0), box
end

local function shrink(source: Instance, drawn: Types.Drawn)
	local fit, root = drawn.Fit, drawn.Flame.Root
	if not fit or not source:IsA("BasePart") or not root:IsA("BasePart") then return end

	local frame, box = fitted(source, fit)

	if box ~= root.Size then
		root.Size = box
		root.CFrame = frame
	end
end

local function brush(plant: BasePart, fit: Types.Fit): Flames.Flame?
	local settings = Config.Drawn.Brush
	local wide = (plant.Size.X + plant.Size.Z) / 2
	local frame, box = fitted(plant, fit)
	local share = wide / settings.Wide

	local flame = Flames.Take(Fire.Config.Brush.Kind, visuals(), frame, math.clamp(math.sqrt(share), settings.Scale.X, settings.Scale.Y), math.clamp(share, settings.Amount.X, settings.Amount.Y))

	if flame and flame.Root:IsA("BasePart") then
		flame.Root.Size = box
		Flames.Over(flame, wide * fit.Buried)
	end

	return flame
end

local function wick(at: Attachment, kind: string): Flames.Flame?
	local part = at.Parent
	return if part and part:IsA("BasePart") then Flames.Take(kind, part, at.CFrame) else nil
end

local function swing(source: Instance, drawn: Types.Drawn, elapsed: number)
	local holder = source:FindFirstAncestorOfClass("Model")
	local root = holder and holder:FindFirstChild("HumanoidRootPart")
	if not source:IsA("Attachment") or not root or not root:IsA("BasePart") then return end

	local at = root.CFrame:PointToObjectSpace(source.WorldPosition)
	local moved = if drawn.At then (at - drawn.At).Magnitude / math.max(elapsed, 1e-3) else 0

	drawn.At = at
	Flames.Stream(drawn.Flame, moved >= Config.Drawn.Swing)
end

local function open(source: Instance)
	local kind = Fire.Kind(source)
	local fit = if not source:IsA("BasePart") then nil elseif source.CanCollide then Config.Drawn.Brush.Solid else Config.Drawn.Brush.Loose
	local flame = if fit then brush(source :: BasePart, fit) elseif source:IsA("Attachment") and kind then wick(source, kind) else nil
	if not flame then return end

	local began = source:GetAttribute(Fire.Config.Began)
	local fresh = typeof(began) == "number" and workspace:GetServerTimeNow() - began < 1

	if fresh then
		Flames.Catch(flame)
		SoundService:TryPlay(Config.Sounds.Ignite, { Parent = source, Gain = Config.Drawn.Gain })
	end

	shown[source] = { Flame = flame, Fit = fit, Began = if fresh then os.clock() else 0, Ends = 0 }
end

local function close(source: Instance, drawn: Types.Drawn, clock: number)
	shown[source] = nil

	if drawn.Flame.Root:IsDescendantOf(workspace) then
		Flames.Drop(drawn.Flame, true)
	end

	if drawn.Ends - clock > 1 and source:IsDescendantOf(workspace) then
		SoundService:TryPlay(Config.Sounds.Out, { Parent = source })
	end
end

local function step(elapsed: number)
	local chosen, clock = nearest(), workspace:GetServerTimeNow()

	for source, drawn in shown do
		if not chosen[source] then
			close(source, drawn, if Fire.IsDrawn(source) then math.huge else clock)
		end
	end

	for source in chosen do
		if not shown[source] then
			open(source)
		end

		local drawn = shown[source]
		if not drawn then continue end

		swing(source, drawn, elapsed)
		shrink(source, drawn)
		drawn.Ends = clock + math.min(Fire.Left(source, clock), 1e6)

		local grown = Config.Least + (1 - Config.Least) * math.min((os.clock() - drawn.Began) / Config.Drawn.Grow, 1)
		Flames.Strength(drawn.Flame, math.max(math.min(grown, (drawn.Ends - clock) / drawn.Flame.Entry.Sink), Config.Least))
	end
end

function Drawn.Run()
	local elapsed = Config.Drawn.Poll

	while true do
		step(elapsed)
		elapsed = task.wait(Config.Drawn.Poll)
	end
end

return Drawn
