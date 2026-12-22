--[[@
	**Cycle**: an archer's draw, hold, shot and reload, timed by the same clips and settings a player's are
	- Clips play here, on the server, and replicate
	- The phase is published in the attributes a player's client reports (`ProjectileState`), so every client already nocks the arrow, bends the arms and plays the draw, shot and reload sounds
]]
local Jloader = require("@game/ReplicatedStorage/JLoader")
local CombatConfig = require("@game/ReplicatedStorage/Modules/Client/Controllers/Character/CombatHandler/Config")
local Projectile = require("@game/ReplicatedStorage/Modules/Client/Controllers/Character/CombatHandler/@Components/ProjectileAttackComponent/Config")
local Weapon = require("@game/ReplicatedStorage/Modules/Client/Controllers/Character/CombatHandler/@Components/ProjectileAttackComponent/Weapon")

local Aim = require("./Aim")
local Config = require("./Config")
local Types = require("./Types")

type Archer = Types.Archer

local Cycle = {}

local function stop(archer: Archer, key: string, fade: number)
	local track = archer.Tracks[key]
	if not track then return end

	archer.Tracks[key] = nil
	track:Stop(fade)
end

local function play(archer: Archer, key: string, fade: number, loop: boolean): number
	local projectile = CombatConfig:ResolveRanged(archer.Weapon)
	local speed = Weapon.Speed(archer.Model, projectile, key)
	local start = Weapon.Start(projectile, key)
	local track = Jloader.GlobalFunctions.AnimatorService:PlayTrack(archer.Model, Weapon.AnimationName(archer.Weapon, projectile, key), {
		Priority = Projectile.Priority,
		FadeTime = fade,
		Loop = loop,
		Speed = speed,
	})

	if not track then return Projectile.FallbackLength / speed end

	local length = if track.Length > 0 then track.Length else Projectile.FallbackLength

	if track.Length > start then
		track.TimePosition = start
	end

	archer.Tracks[key] = track

	return math.max(length - start, 0) / speed
end

local function publish(archer: Archer, phase: Types.Phase, nocked: boolean)
	archer.Phase = phase
	archer.Model:SetAttribute("ProjectileState", phase)
	archer.Model:SetAttribute("ProjectileNocked", nocked)
	archer.Model:SetAttribute("ProjectileStateAt", workspace:GetServerTimeNow())
end

function Cycle.Rest(archer: Archer)
	if archer.Phase == "Idle" then return end

	for key in table.clone(archer.Tracks) do
		stop(archer, key, Projectile.Fades.Stop)
	end

	Aim.Relax(archer)
	publish(archer, "Idle", true)
end

local function draw(archer: Archer, now: number)
	stop(archer, "reload", Projectile.Fades.Draw)
	archer.Ends = now + play(archer, "draw", Projectile.Fades.Draw, false) - Projectile.Fades.Hold
	publish(archer, "Drawing", true)
end

local function hold(archer: Archer, now: number)
	play(archer, "hold", Projectile.Fades.Hold, true)
	stop(archer, "draw", Projectile.Fades.Hold)
	archer.Ends = now + Config.Hold
	publish(archer, "Holding", true)
end

local function loose(archer: Archer, now: number, origin: Vector3, direction: Vector3)
	archer.Ends = now + play(archer, "fire", Projectile.Fades.Fire, false) - Projectile.Fades.Reload
	stop(archer, "hold", Projectile.Fades.Fire)
	publish(archer, "Firing", false)

	Jloader.GetService("RangedService"):Loose(archer.Model, origin, direction, archer.Mode.Harmless)
	archer.Pass = archer.Pass % #archer.Mode.Passes + 1
end

local function reload(archer: Archer, now: number)
	archer.Ends = now + play(archer, "reload", Projectile.Fades.Reload, false) - Projectile.Fades.Draw
	stop(archer, "fire", Projectile.Fades.Reload)
	publish(archer, "Reloading", true)
end

function Cycle.Step(archer: Archer, now: number)
	local head = Aim.Target(archer)

	if not head then
		Cycle.Rest(archer)
		return
	end

	local origin, direction, point = Aim.Shot(archer, head)
	Aim.Stand(archer, direction)

	if archer.Phase == "Idle" then
		draw(archer, now)
		return
	end

	if now < archer.Ends then return end

	if archer.Phase == "Drawing" then
		hold(archer, now)
	elseif archer.Phase == "Holding" then
		if Aim.Clear(archer, origin, point) then
			loose(archer, now, origin, direction)
		else
			archer.Ends = now + Config.Blocked
		end
	elseif archer.Phase == "Firing" then
		reload(archer, now)
	else
		draw(archer, now)
	end
end

return Cycle
