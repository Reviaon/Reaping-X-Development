--[[@
	**RetrievalHandler**: flies the helicopter that collects a fallen tribute's body, on every client
	- **From one plan:** `RetrievalService.Dispatch` sends each flight's points and server times once (`RetrievalLibrary.Plan`); every frame each client works out where everything is at the server's time, so every screen sees the same flight
	- **Rig** (`Rig`): the model is rigged once (welded to one anchored root; each rotor on a Motor6D; the stretcher its own welded assembly hanging on a Beam), then copied per flight; a frame costs one CFrame for the helicopter, one for the stretcher and two joint turns
	- **Flight** (`Flight`): never straight: a seeded sweep to one side on the way in, crabbing into the hover; a lift-off before it curves away; the nose following where it goes; a hover that is never still: gusts push it off and it pulls back with a little overshoot, leaning into every correction, while the airframe rocks under the rotor; light turbulence throughout; and a lean from its own acceleration
	- **Stretcher** (`Stretcher`): lowered and raised on the cable, trailing a little as the helicopter shifts
	- **The body** (`Body`): when the server marks the corpse `CorpseGrabbed`, each client copies it, hides the original, lifts the copy onto the stretcher exactly as it lay (its ragdoll pose held) and carries it up; the server removes the real body
	- **Through the border** (`Breach`): it comes out of the arena's border and leaves back through it; only what is inside is drawn, so it emerges part by part, and the border's cells glow softly where it comes through
	- **Rotor wash** (`Wash`): low over the body it posts a gust (`GlobalFunctions.Gusts`) that pushes grass, bushes and leaves outward under it, and (`Downwash`) stands Jae's `HeliHoverSurface` on the surface under it, tinted that surface's colour, with ripples over water; only on clients whose camera is near
	- **Rumble** (`Rumble`): a subtle, churning camera shake for anyone near the nearest helicopter
	- **Far away** (`Detail`): flights past it update only every `Slow` seconds
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Jloader = require(ReplicatedStorage:WaitForChild("JLoader"))
local RetrievalHandler = Jloader.CreateHandler({ Name = script.Name })

local RetrievalLibrary = require("@game/ReplicatedStorage/Libraries/CharacterLibrary/RetrievalLibrary")

local Body = require("@self/Body")
local Breach = require("@self/Breach")
local Config = require("@self/Config")
local Flight = require("@self/Flight")
local Rig = require("@self/Rig")
local Rumble = require("@self/Rumble")
local Stretcher = require("@self/Stretcher")
local Types = require("@self/Types")
local Wash = require("@self/Wash")

type Flying = {
	Plan: RetrievalLibrary.Plan,
	Rig: Types.Rig,
	Veil: Types.Veil,
	Reach: number,
	Lifted: Types.Lifted?,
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

	flights[plan.Id] = { Plan = plan, Rig = rig, Veil = Breach.Make(rig), Reach = Stretcher.Reach(plan, rig.Stow), Lifted = nil, UpdatedAt = -math.huge }

	if rig.Sound then
		rig.Sound.Volume = 0
		rig.Sound:Play()
	end
end

local function sound(flying: Flying, now: number)
	local playing = flying.Rig.Sound
	if not playing then return end

	local plan = flying.Plan
	local fade = Config.Sound.Fade
	local share = math.clamp(math.min((now - plan.Start) / fade, (plan.Gone - now) / fade), 0, 1)

	playing.Volume = flying.Rig.Volume * share
end

local function body(flying: Flying, now: number, stretcher: CFrame)
	local plan = flying.Plan

	if not flying.Lifted and now >= plan.Lowered and now < plan.Leave then
		local corpse = Body.Find(plan.Id)
		local into = folder()

		if corpse and into then
			flying.Lifted = Body.Take(corpse, into, stretcher)
		end
	end

	local lifted = flying.Lifted
	if not lifted then return end

	Body.Place(lifted, stretcher, math.clamp((now - plan.Lowered) / Config.Body.Load, 0, 1))
end

local function update(flying: Flying, now: number, eye: Vector3?)
	local plan, rig = flying.Plan, flying.Rig
	local pose, acceleration = Flight.Pose(plan, now)

	rig.Root.CFrame = pose * rig.Turn

	if rig.Main then
		rig.Main.Transform = CFrame.Angles((now * Config.Spin.Main) % (math.pi * 2), 0, 0)
	end

	if rig.Tail then
		rig.Tail.Transform = CFrame.Angles((now * Config.Spin.Tail) % (math.pi * 2), 0, 0)
	end

	local out = Stretcher.Out(plan, now, flying.Reach)
	local stretcher = Stretcher.Frame(rig.Root.CFrame, rig.Stow, out, flying.Reach, acceleration, Flight.Still(plan) * rig.Turn * rig.Stow)

	rig.StretcherRoot.CFrame = stretcher
	rig.Cable.Enabled = out > Config.Cable.Shown

	body(flying, now, stretcher)
	Breach.Step(flying.Veil, rig.Root.Position, now, flying.Lifted)
	sound(flying, now)
	Wash.Step(plan.Id, rig.Root.Position, plan.Ground.Y, eye)
end

local function step()
	if not next(flights) then return end

	local now = workspace:GetServerTimeNow()
	local camera = workspace.CurrentCamera
	local eye = camera and camera.CFrame.Position

	local nearest = math.huge

	for id, flying in flights do
		if now >= flying.Plan.Gone or not flying.Rig.Model.Parent then
			finish(id)
			continue
		end

		local distance = if eye then (flying.Rig.Root.Position - eye).Magnitude else math.huge
		local far = distance > Config.Detail

		nearest = math.min(nearest, distance)

		if far and now - flying.UpdatedAt < Config.Slow then continue end

		flying.UpdatedAt = now
		update(flying, now, eye)
	end

	Rumble.Step(nearest, os.clock())
end

function RetrievalHandler:Load()
	Jloader.GetService("RetrievalService").Dispatch:Connect(start)
	RunService:BindToRenderStep(script.Name, Enum.RenderPriority.Last.Value, step)

end

return RetrievalHandler
