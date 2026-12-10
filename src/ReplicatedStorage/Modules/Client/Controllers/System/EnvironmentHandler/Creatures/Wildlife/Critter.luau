local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Jloader = require(ReplicatedStorage:WaitForChild("JLoader"))

local EnvironmentLibrary = require("@game/ReplicatedStorage/Libraries/EnvironmentLibrary")

local Config = require("../../Config")
local Types = require("../../Types")

type Critter = Types.Critter

local Flight = EnvironmentLibrary.Flight

local Critter = {}

local FADE = 0.2

local function loadTracks(critter: Critter)
	local animator = critter.Model:FindFirstChildWhichIsA("Animator", true)
	if not animator then return end

	for key, name in critter.Def.Animations do
		local animation = Jloader.GlobalFunctions.AnimatorService:GetAnimation(name)
		if not animation then continue end

		local loaded, track = pcall(animator.LoadAnimation, animator, animation)
		if not loaded then continue end

		track.Looped = true
		critter.Tracks[key] = track
	end
end

function Critter.new(id: number, kind: string, def: any, template: Model, clipSpeed: number, position: Vector3, heading: Vector3, seed: number, parent: Instance): Critter
	local model = template:Clone()

	model:PivotTo(CFrame.lookAt(position, position + heading))
	model.Parent = parent

	local critter: Critter = {
		Id = id,
		Kind = kind,
		Def = def,
		Model = model,
		Root = model.PrimaryPart :: BasePart,
		Body = Flight.new(position, heading, seed),
		Parts = {},
		Tracks = {},
		Playing = nil,
		Speed = 0,
		ClipSpeed = clipSpeed,
		Frenzy = false,
		Drift = Vector3.zero,
		Alpha = 0,
		Shown = 0,
		Leaving = false,
	}

	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") and part.Transparency < 1 then
			critter.Parts[part] = part.Transparency
			part.Transparency = 1
		end
	end

	loadTracks(critter)

	return critter
end

local function correct(critter: Critter, position: Vector3)
	local body = critter.Body
	local off = body.Position - position

	if critter.Shown > 0 and off.Magnitude < Config.WildlifeSnap then
		critter.Drift += off
	end

	body.Position = position
end

function Critter.Apply(critter: Critter, op: { any })
	local code, body = op[1], critter.Body

	if code == "F" then
		correct(critter, op[3])
		Flight.TakeOff(body, critter.Def)
		Flight.FlyTo(body, op[5], op[6])
		body.Velocity = op[4]
		critter.Frenzy = false
	elseif code == "C" then
		correct(critter, op[3])

		if op[5] then
			Flight.Chase(body, { Part = op[5], Offset = op[6] }, op[7])
		end

		body.Velocity = op[4]
		critter.Frenzy = false
	elseif code == "S" then
		if not op[4] then
			correct(critter, op[3])
			return
		end

		if not op[8] then
			correct(critter, op[3])
		end

		Flight.SitOn(body, { Part = op[4], Offset = op[5] }, op[6])
		body.Sitting = op[8] == true
		critter.Frenzy = op[7] == true
	end
end

function Critter.Play(critter: Critter, key: string, speed: number)
	if critter.Playing == key then
		if critter.Speed ~= speed then
			critter.Speed = speed
			local track = critter.Tracks[key]

			if track then
				track:AdjustSpeed(speed)
			end
		end

		return
	end

	for name, track in critter.Tracks do
		if name == key then
			track:Play(FADE, 1, speed)
		elseif track.IsPlaying then
			track:Stop(FADE)
		end
	end

	critter.Playing = key
	critter.Speed = speed
end

local function stopAll(critter: Critter)
	for _, track in critter.Tracks do
		track:Stop(0)
	end

	critter.Playing = nil
end

function Critter.Fade(critter: Critter, target: number, delta: number)
	local step = delta / math.max(critter.Def.Fade, 0.05)
	local alpha = if target > critter.Alpha then math.min(critter.Alpha + step, target) else math.max(critter.Alpha - step, target)

	critter.Alpha = alpha

	if math.abs(alpha - critter.Shown) < 0.01 and alpha ~= 0 and alpha ~= 1 then return end
	if alpha == critter.Shown then return end

	critter.Shown = alpha

	for part, rest in critter.Parts do
		part.Transparency = 1 - (1 - rest) * alpha
	end

	if alpha <= 0 then
		stopAll(critter)
	end
end

function Critter.Step(critter: Critter, delta: number)
	local body = critter.Body
	local frame = Flight.Step(body, critter.Def, delta)

	critter.Drift *= math.exp(-Config.WildlifeSettle * delta)

	if critter.Shown <= 0 then return end

	if frame then
		critter.Root.CFrame = frame + critter.Drift
	end

	local swarm = critter.Def.Swarm
	local frenzy = if critter.Frenzy and body.Sitting and swarm then swarm.Frenzy else 1

	Critter.Play(critter, if body.Sitting then "Sit" else "Fly", critter.ClipSpeed * frenzy)
end

function Critter.Destroy(critter: Critter)
	for _, track in critter.Tracks do
		track:Stop(0)
		track:Destroy()
	end

	critter.Model:Destroy()
end

return Critter
