local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Jloader = require("@game/ReplicatedStorage/JLoader")
local Config = require("./Config")
local Types = require("./Types")
local Kit = require("@self/Kit")

local Limbs = {}

local settings = Config.Limbs
local swimmers: { [Model]: Types.LimbSwimmer } = {}
local random = Random.new()
local due = 0

local function floating(root: BasePart): number?
	local surface, _, depth = Jloader.GlobalFunctions.Water.At(root.Position, settings.Slack)

	if surface and depth and depth >= settings.MinDepth and depth <= settings.MaxDepth then
		return surface
	end

	return nil
end

local function build(character: Model, root: BasePart): Types.LimbSwimmer
	local limbs = {}

	for name, spec in settings.Parts do
		local part = character:FindFirstChild(name)

		if part and part:IsA("BasePart") then
			local attachment, emitters = Kit.Wake(spec.Scale)

			table.insert(limbs, {
				Part = part,
				Spec = spec,
				Attachment = attachment,
				Emitters = emitters,
				Last = nil,
				Hand = nil,
				Ready = 0,
				Lit = false,
			})
		end
	end

	local splash, bursts, sound = Kit.Splash()

	return {
		Character = character,
		Root = root,
		Limbs = limbs,
		Splash = splash,
		Bursts = bursts,
		Sound = sound,
		Surface = root.Position.Y,
		Wanted = true,
		Quiet = 0,
		Splashed = false,
	}
end

local function dark(limb: Types.Limb)
	if not limb.Lit then return end

	limb.Lit = false

	for _, entry in limb.Emitters do
		entry.Emitter.Enabled = false
	end
end

local function release(swimmer: Types.LimbSwimmer)
	local hosts: { Attachment } = { swimmer.Splash }

	for _, limb in swimmer.Limbs do
		dark(limb)
		table.insert(hosts, limb.Attachment)
	end

	swimmers[swimmer.Character] = nil

	task.delay(settings.Linger, function()
		for _, attachment in hosts do
			attachment:Destroy()
		end
	end)
end

local function scan()
	local camera = workspace.CurrentCamera
	if not camera or not Kit.Ready() then return end

	local origin = camera.CFrame.Position
	local reach = settings.Reach * Jloader.GlobalFunctions.Detail.Lerp(settings.Least, 1)
	local count = 0
	local seen: { [Model]: boolean } = {}

	for _ in swimmers do
		count += 1
	end

	for _, player in Players:GetPlayers() do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")

		if not character or not root or not root:IsA("BasePart") or not humanoid or humanoid.Health <= 0 then continue end
		if Jloader.GlobalFunctions.Water.Dry(character) then continue end
		if (root.Position - origin).Magnitude > reach then continue end

		local surface = floating(root)
		if not surface then continue end

		local swimmer = swimmers[character]

		if not swimmer then
			if count >= settings.MaxSwimmers then continue end

			swimmer = build(character, root)
			swimmers[character] = swimmer
			count += 1
		end

		swimmer.Wanted = true
		swimmer.Surface = surface
		seen[character] = true
	end

	for character, swimmer in swimmers do
		if not seen[character] then
			swimmer.Wanted = false
		end
	end
end

local function ends(part: BasePart): (Vector3, Vector3)
	local axis = part.CFrame.YVector * (part.Size.Y / 2)
	return part.Position + axis, part.Position - axis
end

local function lowest(part: BasePart): (number, number)
	local cframe, half = part.CFrame, part.Size / 2
	local reach = math.abs(cframe.XVector.Y) * half.X + math.abs(cframe.YVector.Y) * half.Y + math.abs(cframe.ZVector.Y) * half.Z

	return part.Position.Y - reach, part.Position.Y + reach
end

local function crossing(part: BasePart, surface: number): Vector3?
	local low, high = lowest(part)
	if low >= surface or high <= surface then return nil end

	local a, b = ends(part)

	if (a.Y - surface) * (b.Y - surface) < 0 then
		local t = (surface - b.Y) / (a.Y - b.Y)
		local point = b:Lerp(a, t)

		return Vector3.new(point.X, surface, point.Z)
	end

	return Vector3.new(part.Position.X, surface, part.Position.Z)
end

local function splash(swimmer: Types.LimbSwimmer, at: Vector3, speed: number)
	if swimmer.Splashed then return end

	swimmer.Splashed = true
	swimmer.Splash.WorldPosition = at + Vector3.yAxis * settings.Lift

	local share = math.clamp(speed / settings.SplashFull, 0.35, 1) * Jloader.GlobalFunctions.Detail.Lerp(settings.Least, 1)

	for _, entry in swimmer.Bursts do
		entry.Emitter:Emit(math.max(math.floor(entry.Burst * settings.SplashBurst * share + 0.5), 1))
	end

	Jloader.GlobalFunctions.Ripples.Emit(settings.Ripple, at, nil, { Scale = settings.RippleScale * math.max(share, settings.RippleLeast) })

	local now = os.clock()
	local sound = swimmer.Sound

	if sound and now >= swimmer.Quiet then
		swimmer.Quiet = now + settings.SoundGap
		sound.PlaybackSpeed = random:NextNumber(settings.SplashPitch.Min, settings.SplashPitch.Max)
		sound.Volume = settings.SplashVolume * share
		sound.TimePosition = 0
		sound:Play()
	end
end

local function step(delta: number)
	due -= delta

	if due <= 0 then
		due = settings.Scan
		scan()
	end

	if next(swimmers) == nil then return end

	debug.profilebegin("LimbWater")

	local detail = Jloader.GlobalFunctions.Detail.Lerp(settings.Least, 1)
	local now = os.clock()

	for character, swimmer in swimmers do
		if not character.Parent or not swimmer.Root.Parent or not swimmer.Wanted then
			release(swimmer)
			continue
		end

		local surface = floating(swimmer.Root)

		if not surface then
			swimmer.Wanted = false
			continue
		end

		swimmer.Surface = surface
		swimmer.Splashed = false

		for _, limb in swimmer.Limbs do
			local part = limb.Part
			if not part.Parent then continue end

			local _, hand = ends(part)
			local before = limb.Hand

			if limb.Spec.Splash and before and delta > 0 and now >= limb.Ready then
				local falling = (before.Y - hand.Y) / delta

				if before.Y > surface and hand.Y <= surface and falling >= settings.SplashSpeed then
					limb.Ready = now + settings.SplashGap
					splash(swimmer, Vector3.new(hand.X, surface, hand.Z), falling)
				end
			end

			limb.Hand = hand

			local at = crossing(part, surface)

			if not at then
				limb.Last = nil
				dark(limb)
				continue
			end

			local last = limb.Last
			local speed = if last and delta > 0 then Vector3.new(at.X - last.X, 0, at.Z - last.Z).Magnitude / delta else 0
			limb.Last = at

			if speed < settings.MinSpeed then
				dark(limb)
				continue
			end

			limb.Attachment.WorldPosition = at + Vector3.yAxis * settings.Lift

			local share = math.clamp(speed / settings.FullSpeed, 0, 1) * limb.Spec.Rate * detail

			for _, entry in limb.Emitters do
				entry.Emitter.Rate = entry.Rate * share
				entry.Emitter.Enabled = true
			end

			limb.Lit = true
		end
	end

	debug.profileend()
end

function Limbs.Run()
	RunService.RenderStepped:Connect(step)
end

return Limbs
