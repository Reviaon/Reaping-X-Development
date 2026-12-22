--[[@
	**RetrievalHandler**: flies the helicopter that collects a fallen tribute's body, on every client
	- **From one plan:** `RetrievalService.Dispatch` sends each flight's points and server times once (`RetrievalLibrary.Plan`); every frame each client works out where everything is at the server's time, so every screen sees the same flight
	- **Rig** (`Rig`): the model is rigged once (welded to one anchored root at the hatch's mouth; rotors, hatch doors, winch turntable and turret each on a Motor6D about their own pivots; the claw its own assembly with its jaws on joints), then copied per flight; a frame costs one CFrame for the helicopter, one for the claw, one stretch of the cables and a handful of joint turns
	- **Flight** (`GlobalFunctions.World.Carrier`, shared with the server so both know where it is): it comes out of the border fast, dives onto the treetops and skims them, then flares nose up and slides round the body into the hover, swinging a little past it; a lift-off before it curves away; the nose following where it goes; a hover that is never still: gusts push it off and it pulls back with a little overshoot, leaning into every correction; and it flies as something held up by two rotors, one in each wing: nose down for as long as it flies forward, nose up to brake, a wing dropped to turn or slide, leaning just before it moves, about the line between the rotors, each wing riding up and down on its own
	- **Hoist** (`Hoist`): over the body the hatch doors swing open, the claw comes down through them with the `Cables` mesh stretched to it, opens its jaws once clear, turns (with its winch) to straddle the body, shuts them round it, rises and turns back, and the doors shut behind it
	- **The body** (`Body`): when the server marks the corpse `CorpseGrabbed`, each client copies it, hides the original, holds the copy in the claw exactly as it lay (its ragdoll pose held) and carries it up; the server removes the real body
	- **Through the border** (`Breach`): it comes out of the arena's border and leaves back through it; only what is inside is drawn, so it emerges part by part, and the border's cells glow softly where it comes through
	- **Rotor wash** (`Wash`): low over the body it posts a gust (`GlobalFunctions.Gusts`) that pushes grass, bushes and leaves outward under it, and (`Downwash`) stands Jae's `HeliHoverSurface` on the surface under each rotor, tinted that surface's colour, with ripples over water; only on clients whose camera is near
	- **Turret** (`Turret`): when the server sets it on a tribute (`Engage`) its guns swing round and follow them, and each `Round` the server fires flies from the muzzles (`Muzzle`, `Rounds`: a glowing round, its tracer and the wake it leaves) until it strikes the world, water, or its target (`Landed`, which spews `Blood`), knocking the view of anyone near its path; shots that bounce off the hull spark
	- **Flown hard** (`Airflow`, `Voice`): vapour off its wing tips when it banks and flares, its engines glowing while they drive it, and its engine loops (`Storage.Sounds.Environment.Carrier.Engine`, layered) rising as it comes at you and dropping as it goes over
	- **Rumble** (`Rumble`): a subtle, churning camera shake for anyone near the nearest helicopter, more as it goes over fast
	- **Far away** (`Detail`): flights past it update only every `Slow` seconds
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Jloader = require(ReplicatedStorage:WaitForChild("JLoader"))
local RetrievalHandler = Jloader.CreateHandler({ Name = script.Name })

local Carrier = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Carrier")
local RetrievalLibrary = require("@game/ReplicatedStorage/Libraries/CharacterLibrary/RetrievalLibrary")
local Hit = require("@game/ReplicatedStorage/Modules/Effects/Combat/Hit")

local Airflow = require("@self/Airflow")
local Body = require("@self/Body")
local Breach = require("@self/Breach")
local Config = require("@self/Config")
local Hoist = require("@self/Hoist")
local Rig = require("@self/Rig")
local Rounds = require("@self/Rounds")
local Rumble = require("@self/Rumble")
local Turret = require("@self/Turret")
local Types = require("@self/Types")
local Voice = require("@self/Voice")
local Wash = require("@self/Wash")

type Flying = {
	Plan: RetrievalLibrary.Plan,
	Rig: Types.Rig,
	Veil: Types.Veil,
	Still: CFrame,
	Heading: Vector3,
	Reach: number,
	Lifted: Types.Lifted?,
	Guns: Types.Guns,
	Airflow: Types.Airflow,
	Voice: Types.Voice,
	Speed: number,
	UpdatedAt: number,
}

local flights: { [number]: Flying } = {}

local function folder(): Instance?
	local found: Instance? = workspace

	for _, segment in Config.Folder do
		found = found and found:FindFirstChild(segment)
	end

	return found
end

local function finish(id: number)
	local flying = flights[id]
	if not flying then return end

	flights[id] = nil
	Carrier.Remove(id)
	Wash.Remove(id)
	Rig.Remove(flying.Rig)

	if flying.Lifted then
		Body.Remove(flying.Lifted)
	end
end

local function start(plan: RetrievalLibrary.Plan)
	if type(plan) ~= "table" or flights[plan.Id] or workspace:GetServerTimeNow() >= plan.Gone then return end

	local rig = Rig.Spawn()
	if not rig then return end

	local still = Carrier.Still(plan)

	flights[plan.Id] = {
		Plan = plan,
		Rig = rig,
		Veil = Breach.Make(rig),
		Still = still,
		Heading = Hoist.Heading(plan, still),
		Reach = Hoist.Reach(plan, rig.Stow),
		Lifted = nil,
		Guns = Turret.Make(rig),
		Airflow = Airflow.Make(rig),
		Voice = Voice.Make(rig),
		Speed = 0,
		UpdatedAt = -math.huge,
	}

	Carrier.Add(plan)
end

local function body(flying: Flying, now: number, claw: CFrame)
	local plan = flying.Plan

	if not flying.Lifted and now >= plan.Lowered and now < plan.Leave then
		local corpse = Body.Find(plan.Id)
		local into = folder()

		if corpse and into then
			flying.Lifted = Body.Take(corpse, into, claw)
		end
	end

	local lifted = flying.Lifted
	if not lifted then return end

	Body.Place(lifted, claw, Hoist.Grip(plan, now))
end

local function swing(joints: { Types.Joint }, degrees: number)
	for _, joint in joints do
		joint.Motor.Transform = CFrame.Angles(0, 0, math.rad(degrees) * joint.Side)
	end
end

local function hoist(flying: Flying, now: number, pose: CFrame, acceleration: Vector3): CFrame
	local plan, rig = flying.Plan, flying.Rig
	local out = Hoist.Out(plan, now, flying.Reach)
	local claw, turned = Hoist.Frame(pose, rig.Stow, out, flying.Reach, acceleration, flying.Still, flying.Heading)

	rig.ClawRoot.CFrame = claw
	swing(rig.Doors, Hoist.Doors(plan, now) * Config.Doors)
	swing(rig.Jaws, Hoist.Jaws(plan, now, out, rig.Stow))

	if rig.Table then
		rig.Table.Motor.Transform = CFrame.Angles(0, turned, 0)
	end

	Hoist.Stretch(rig, turned, claw)

	return claw
end

local function update(flying: Flying, now: number, eye: Vector3?, near: boolean)
	local plan, rig = flying.Plan, flying.Rig
	local pose, acceleration = Carrier.Pose(plan, now)
	local velocity = Carrier.Velocity(plan, now)
	local elapsed = math.clamp(now - flying.UpdatedAt, 0, 0.25)

	flying.Speed = velocity.Magnitude

	rig.Root.CFrame = pose

	for _, rotor in rig.Rotors do
		rotor.Motor.Transform = CFrame.Angles(0, -rotor.Side * ((now * Config.Spin) % (math.pi * 2)), 0)
	end

	body(flying, now, hoist(flying, now, pose, acceleration))
	Turret.Step(flying.Guns, rig, pose, elapsed)
	Breach.Step(flying.Veil, rig.Root.Position, now, flying.Lifted)
	Airflow.Step(flying.Airflow, pose, velocity, acceleration, near and not flying.Veil.Clipped, elapsed)
	Voice.Step(flying.Voice, rig.Root.Position, plan, now, eye, velocity, acceleration, elapsed)
	Wash.Step(plan.Id, rig, Carrier.Floor(plan, now), eye)
end

local function step()
	Rounds.Step()

	if not next(flights) then return end

	local now = workspace:GetServerTimeNow()
	local camera = workspace.CurrentCamera
	local eye = camera and camera.CFrame.Position

	local nearest, speed = math.huge, 0

	for id, flying in flights do
		if now >= flying.Plan.Gone or not flying.Rig.Model.Parent then
			finish(id)
			continue
		end

		local distance = if eye then (flying.Rig.Root.Position - eye).Magnitude else math.huge
		local far = distance > Config.Detail

		if distance < nearest then
			nearest, speed = distance, flying.Speed
		end

		if far and now - flying.UpdatedAt < Config.Slow then continue end

		update(flying, now, eye, not far)
		flying.UpdatedAt = now
	end

	Rumble.Step(nearest, speed, os.clock())
end

local function engage(id: number, target: Instance?)
	local flying = flights[id]
	if not flying then return end

	flying.Guns.Target = if target and target:IsA("Model") then target else nil
end

local function round(id: number, number: number, point: Vector3, normal: Vector3?, wet: boolean)
	local flying = flights[id]
	local into = folder()
	if not flying or not into then return end

	Turret.Round(flying.Guns, number, point, normal, wet, into)
end

local function landed(number: number, target: Instance?, point: Vector3, travel: Vector3)
	if target and target:IsA("Model") then
		Rounds.Land(number, target, point, travel)
	end
end

local function strike(_: number, position: Vector3, normal: Vector3)
	local glance = Config.Glance

	Hit.SpawnParticles(nil, glance.Effect, position, normal, glance.Color)
	Jloader.GlobalFunctions.SoundService:TryPlay(glance.Heard, { Position = position })
end

function RetrievalHandler:Load()
	local RetrievalService = Jloader.GetService("RetrievalService")

	RetrievalService.Dispatch:Connect(start)
	RetrievalService.Engage:Connect(engage)
	RetrievalService.Round:Connect(round)
	RetrievalService.Landed:Connect(landed)
	Carrier.Struck:Connect(strike)
	RunService:BindToRenderStep(script.Name, Enum.RenderPriority.Last.Value, step)
end

return RetrievalHandler
