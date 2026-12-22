local Jloader = require("@game/ReplicatedStorage/JLoader")
local Fire = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Fire")

local Brush = require("./Brush")
local Burns = require("./Burns")
local Config = require("./Config")
local Types = require("./Types")

local StatusService = Jloader.GlobalFunctions.StatusService

local Pass = {}

local touched: { [Model]: number } = {}
local stood: { [Model]: number } = {}

local function live(): { Instance }
	local world = workspace:FindFirstChild("World")
	local folder = world and world:FindFirstChild("Live")

	return if folder then folder:GetChildren() else {}
end

local function between(from: Fire.Piece, to: Fire.Piece): number
	local at = Fire.Parts.Frame(from).Position

	if from:IsA("BasePart") then
		local half = from.Size / 2
		at = from.CFrame * from.CFrame:PointToObjectSpace(Fire.Parts.Frame(to).Position):Max(-half):Min(half)
	end

	return Fire.Parts.Gap(to, at) - (if to:IsA("Bone") or from:IsA("Bone") then Config.Touch.Bone else Config.Touch.Reach)
end

local function meets(burner: Model, known: Types.Burning, other: Model): string?
	local name: string?, least = nil, 0

	for _, piece in Fire.Parts.All(burner) do
		if not known.Parts[piece.Name] then continue end

		for _, theirs in Fire.Parts.All(other) do
			local gap = between(piece, theirs)

			if gap <= least then
				name, least = theirs.Name, gap
			end
		end
	end

	return name
end

local function open(model: Model): boolean
	return StatusService:IsAlive(model) and not Burns.Is(model) and not Burns.Safe(model)
end

function Pass.Give(from: Model, to: Model, at: string?): boolean
	return Burns.Is(from) and open(to) and Burns.Start(to, at or "Torso", nil, from)
end

function Pass.Between(a: Model, b: Model)
	if Pass.Give(a, b) then return end

	Pass.Give(b, a, "Right Arm")
end

local function bodies(now: number, folk: { Instance })
	local meeting: { [Model]: boolean } = {}
	local lit: { { From: Model, To: Model, At: string } } = {}

	for burner, known in Burns.Each() do
		for _, other in folk do
			if other == burner or not other:IsA("Model") or meeting[other] then continue end

			local root = other:FindFirstChild("HumanoidRootPart")
			if not root or not root:IsA("BasePart") or (root.Position - known.Root.Position).Magnitude > Config.Touch.Near or not open(other) then continue end

			local name = meets(burner, known, other)
			if not name then continue end

			meeting[other] = true
			touched[other] = touched[other] or now

			if now - touched[other] >= Config.Touch.After then
				table.insert(lit, { From = burner, To = other, At = name })
			end
		end
	end

	for _, pair in lit do
		Pass.Give(pair.From, pair.To, pair.At)
	end

	for model in touched do
		if not meeting[model] then
			touched[model] = nil
		end
	end
end

local function brush(now: number)
	for burner, known in Burns.Each() do
		if known.Root.AssemblyLinearVelocity.Magnitude > Config.Brush.Slow then
			stood[burner] = nil
			continue
		end

		local began = stood[burner] or now
		stood[burner] = began

		if now - began >= Config.Brush.Stood then
			stood[burner] = now
			Brush.At(known.Root.Position - Vector3.yAxis * 2, known.By or burner)
		end
	end

	for model in stood do
		if not Burns.Is(model) then
			stood[model] = nil
		end
	end
end

function Pass.Step(now: number)
	if next(Burns.Each()) == nil then
		table.clear(touched)
		table.clear(stood)
		return
	end

	bodies(now, live())
	brush(now)
end

return Pass
