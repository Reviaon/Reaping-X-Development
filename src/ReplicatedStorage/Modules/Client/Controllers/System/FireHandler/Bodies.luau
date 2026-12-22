local Fire = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Fire")
local Flames = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Effects/Flames")
local SoundService = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Effects/SoundService")

local Config = require("./Config")
local Types = require("./Types")

local Bodies = {}

local burning: { [Model]: Types.Body } = {}
local count = 0

local function folder(name: string): Instance?
	local world = workspace:FindFirstChild("World")
	return world and world:FindFirstChild(name)
end

local function near(part: BasePart): boolean
	return (workspace.CurrentCamera.CFrame.Position - part.Position).Magnitude <= Config.Range
end

local function bulkOf(model: Model): number
	local _, size = model:GetBoundingBox()
	return math.clamp(math.min(size.X, size.Y, size.Z) * Config.Bone.Share, Config.Bone.Least, Config.Bone.Most)
end

local function fit(body: Types.Body, piece: BasePart | Bone): (Vector3, number, number, number)
	local limb = Config.Limb
	if piece:IsA("Bone") then return Vector3.one * body.Bulk, body.Bulk, math.clamp(body.Bulk, limb.Amount.X, limb.Amount.Y), body.Bulk * Config.Bone.Buried end

	local size = (piece :: BasePart).Size
	local volume = size.X * size.Y * size.Z / limb.Volume
	local scale = math.clamp(math.min(size.X, size.Y, size.Z), Config.Bone.Least, Config.Bone.Most)

	return (size - Vector3.one * limb.Margin):Max(Vector3.one * 0.2), scale, math.clamp(volume, limb.Amount.X, limb.Amount.Y), 0
end

local function catch(model: Model, body: Types.Body, name: string, ends: number)
	local piece = Fire.Parts.Find(model, name)
	if not piece or count >= Config.Most then return end

	local size, scale, amount, buried = fit(body, piece)
	local flame = Flames.Take(Config.Look, folder("Visuals") or workspace, Fire.Parts.Frame(piece), scale, amount)
	if not flame then return end

	Flames.Follow(flame, piece, CFrame.identity, size, buried)
	Flames.Strength(flame, Config.Least)
	Flames.Catch(flame)
	SoundService:TryPlay(Config.Sounds.Ignite, { Parent = body.Root, Gain = if next(body.Parts) then 0.5 else 1 })

	body.Parts[name] = { Flame = flame, Began = os.clock(), Ends = ends }
	count += 1
end

local function release(body: Types.Body, name: string, smoulder: boolean)
	Flames.Drop(body.Parts[name].Flame, smoulder)
	body.Parts[name] = nil
	count -= 1
end

local function start(model: Model): Types.Body?
	local root = model:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") or not near(root) then return nil end

	local glow = Flames.Take(Config.Glow, folder("Visuals") or workspace, root.CFrame)

	if glow then
		Flames.Follow(glow, root, CFrame.identity, Vector3.one)
	end

	return {
		Root = root,
		Humanoid = model:FindFirstChildOfClass("Humanoid"),
		Bulk = bulkOf(model),
		Parts = {},
		Glow = glow,
		Sound = SoundService:TryPlay(Config.Sounds.Burn, { Parent = root, FadeIn = Config.Sounds.Fade, StartAt = math.random() * 20 }),
	}
end

local function stop(model: Model, body: Types.Body, smoulder: boolean)
	burning[model] = nil

	for name in body.Parts do
		release(body, name, smoulder)
	end

	if body.Glow then
		Flames.Drop(body.Glow)
	end

	if body.Sound then
		SoundService:Stop(body.Sound, Config.Sounds.Fade)
	end
end

local function height(part: Types.Part, clock: number): number
	local grown = Config.Least + (1 - Config.Least) * math.min((os.clock() - part.Began) / Config.Grow, 1)
	return math.min(grown, (part.Ends - clock) / part.Flame.Entry.Sink)
end

local function follow(model: Model, body: Types.Body)
	local clock = workspace:GetServerTimeNow()
	local told = Fire.Parts.Read(model)
	local total = 0

	for name, ends in told do
		local part = body.Parts[name]

		if part then
			part.Ends = ends
		else
			catch(model, body, name, ends)
		end
	end

	for name, part in body.Parts do
		if not told[name] then
			release(body, name, true)
			continue
		end

		Flames.Strength(part.Flame, math.max(height(part, clock), Config.Least))
		total += part.Flame.Strength
	end

	if body.Glow then
		Flames.Strength(body.Glow, 0.4 + total * 0.15)
	end
end

local function left(body: Types.Body, clock: number): number
	local most = 0

	for _, part in body.Parts do
		most = math.max(most, part.Ends - clock)
	end

	return most
end

local function keep(model: Model, body: Types.Body)
	if not body.Root:IsDescendantOf(workspace) or not near(body.Root) then
		stop(model, body, false)
		return
	end

	if Fire.IsBurning(model) then
		follow(model, body)
		return
	end

	local humanoid = body.Humanoid

	if humanoid and humanoid.Health <= 0 then
		body.Dies = body.Dies or os.clock() + Config.Linger
		if os.clock() < (body.Dies :: number) then return end
	elseif left(body, workspace:GetServerTimeNow()) > 0.4 then
		SoundService:TryPlay(Config.Sounds.Out, { Parent = body.Root })
	end

	stop(model, body, true)
end

function Bodies.Step()
	for model, body in burning do
		keep(model, body)
	end

	local live = folder("Live")
	if not live then return end

	for _, model in live:GetChildren() do
		if not burning[model] and count < Config.Most and Fire.IsBurning(model) and model:IsA("Model") then
			local body = start(model)

			if body then
				burning[model] = body
			end
		end
	end
end

function Bodies.Run()
	while true do
		Bodies.Step()
		task.wait(Config.Poll)
	end
end

return Bodies
