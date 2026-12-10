local Config = require("../Config")
local Weapon = require("../Weapon")
local Aim = require("../Aiming/Aim")
local Shot = require("./Shot")
local Sounds = require("./Sounds")
local Cursor = require("../Aiming/Cursor")
local Tracks = require("../Pose/Tracks")

local Cycle = {}

local function broadcast(controller, state)
	local relay = controller.RangedRelay

	if relay then
		relay.AimState:Fire(state.phase, state.nocked)
	end
end

local function release(controller, state, projectile)
	state.released = true

	Cursor.Loosed(controller, state)
	Aim.Release(projectile)
	Sounds.Release(controller.Character, projectile)
	Shot.Fire(controller, state, projectile)

	state.style.Loosed(controller, state)
end

function Cycle.StopTracks(state, fade: number)
	Tracks.StopAll(state, fade)
end

function Cycle.Unwatch(state)
	Tracks.Unwatch(state)
end

function Cycle.Enter(controller, state, phase: string)
	local id, projectile = Weapon.Current(controller, state)
	if not id or not projectile then return end

	local fades = Config.Fades

	Tracks.Unwatch(state)
	Tracks.Restance(controller, state, id, projectile, true)

	Sounds.Phase(controller.Character, projectile, phase, state.phase)

	state.phase = phase
	state.phaseStart = os.clock()
	state.clipLength = math.huge

	if phase == "Drawing" then
		Tracks.Stop(state, "reload", fades.Draw)
		state.clipLength = Tracks.Play(controller, state, id, projectile, "draw", false, fades.Draw)
		Tracks.Layer(controller, state, id, projectile, fades.Draw)
		Aim.HoldFov(projectile, true)
		Aim.HoldLock(projectile, true)
	elseif phase == "Holding" then
		Tracks.Layer(controller, state, id, projectile, fades.Hold)
		Tracks.Stop(state, "draw", fades.Hold)
	elseif phase == "Firing" then
		state.released = false
		state.clipLength = Tracks.Play(controller, state, id, projectile, "fire", false, fades.Fire)
		Tracks.Layer(controller, state, id, projectile, fades.Fire)
		Tracks.Stop(state, "draw", fades.Fire)
		Tracks.Watch(state, projectile, "fire", true)
	elseif phase == "Reloading" then
		state.clipLength = Tracks.Play(controller, state, id, projectile, "reload", false, fades.Reload)
		Tracks.Layer(controller, state, id, projectile, fades.Reload)
		Tracks.Stop(state, "fire", fades.Reload)
		Tracks.Watch(state, projectile, "reload", true)
	end

	local handover = Config.NextFade[phase]
	state.phaseLength = math.max(0, state.clipLength - (if handover then fades[handover] else 0))

	broadcast(controller, state)
end

function Cycle.Finish(controller, state)
	Tracks.Unwatch(state)
	Tracks.StopAll(state, Config.Fades.Stop)
	Tracks.Forget(state)

	state.phase = "Idle"
	state.style = nil
	state.kept = nil
	state.settledAt = os.clock()
	state.held = false
	state.queued = false
	state.aimPoint = nil
	state.aimPitch = nil

	if state.savedAutoRotate ~= nil and controller.Humanoid then
		controller.Humanoid.AutoRotate = state.savedAutoRotate
	end

	state.savedAutoRotate = nil
	Aim.HoldFov(nil, false)
	Aim.HoldLock(nil, false)

	if controller.Character then
		controller.StatusService:RemoveStatus(controller.Character, Config.Status)
	end

	if state.combat and state.combat.CurrentBranch == "Projectile" then
		state.combat.CurrentBranch = "Neutral"
	end

	broadcast(controller, state)
end

function Cycle.Cancel(controller, state)
	if state.phase == "Idle" then return end

	state.style.Stopped(state)
	Sounds.Cancel(controller.Character)
	Cycle.Finish(controller, state)
end

function Cycle.Advance(controller, state, projectile)
	local id = Weapon.Current(controller, state)

	if id then
		Tracks.Restance(controller, state, id, projectile, false)
	end

	local elapsed = os.clock() - state.phaseStart
	local releaseReady = if state.releaseMarked ~= nil then state.releaseMarked else elapsed >= (projectile.release_at or 0)

	if state.phase == "Firing" and not state.released and releaseReady then
		release(controller, state, projectile)
	end

	if elapsed < state.phaseLength then return end

	if state.phase == "Drawing" then
		Cycle.Enter(controller, state, if state.queued then "Firing" else "Holding")
		state.queued = false
	elseif state.phase == "Firing" or state.phase == "Reloading" then
		if state.phase == "Firing" and not state.released then
			release(controller, state, projectile)
		end

		local nextPhase = state.style.Next(controller, state)

		if nextPhase then
			Cycle.Enter(controller, state, nextPhase)
		else
			Cycle.Finish(controller, state)
		end
	end
end

return Cycle
