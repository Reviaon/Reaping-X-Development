--[[@
	**Shake**: what holding a full draw costs the arms, for a weapon with `hold_shake`
	- **Steady at first** (`Rest`), then it builds over `Builds` seconds: a slow drift with a fine tremble on top. A shot loosed straight out of the draw has none
	- **Only to look at:** the arms, bow and nocked arrow tremble. The aim line, its landing dot and the shot are taken from steady arms (`Aim.Steady`)
	- **`hold_shake`** is the weapon's share of the full shake, and a stance's own replaces it: a crouched archer looks steadier
	- **`Seen`** is the same for another archer. It is worked out here, nothing is sent
]]
local Config = require("../Config")
local Types = require("../Types")

local Shake = {}

local function smooth(value: number): number
	local share = math.clamp(value, 0, 1)

	return share * share * (3 - 2 * share)
end

local function wander(clock: number, seed: number): number
	return math.clamp(math.noise(clock, seed + 0.37) * 2, -1, 1)
end

local function tremble(clock: number, seed: number): number
	local look = Config.Shake
	local swell = 0.6 + 0.4 * wander(clock * look.Swell, seed + 40)

	return (math.sin(clock * look.Rates.X * 2 * math.pi + seed) + math.sin(clock * look.Rates.Y * 2 * math.pi + seed * 2)) / 2 * swell
end

local function at(clock: number, strength: number): Types.Turn
	local look = Config.Shake

	return {
		Yaw = math.rad(look.Drift * wander(clock * look.Pace, 1) + look.Tremble * tremble(clock, 1)) * strength * look.Across,
		Pitch = math.rad(look.Drift * wander(clock * look.Pace, 7) + look.Tremble * tremble(clock, 7)) * strength,
	}
end

function Shake.Built(held: number): number
	return smooth((held - Config.Shake.Rest) / Config.Shake.Builds)
end

function Shake.Step(state, projectile, stance: Types.Stance?, dt: number)
	local full = if stance and stance.hold_shake then stance.hold_shake else projectile.hold_shake
	local loosing = state.phase == "Firing" and not state.released
	local shaken = state.shaken or 0
	local goal = 0

	if loosing then
		goal = shaken
	elseif typeof(full) == "number" and state.phase == "Holding" then
		goal = Shake.Built(os.clock() - state.phaseStart) * full
	end

	shaken += (goal - shaken) * (1 - math.exp(-Config.Shake.Follow * dt))

	if goal == 0 and shaken < Config.Shake.Still then
		shaken = 0
	end

	state.shaken = shaken
	state.shake = if shaken > 0 then at(os.clock(), shaken) else nil
end

function Shake.Seen(character: Model, projectile, phase: string, since: number): Types.Turn?
	local built = Shake.Built(since)
	if phase ~= "Holding" or typeof(projectile.hold_shake) ~= "number" or built == 0 then return nil end

	local steady = if character:GetAttribute(Config.Shake.Low.Attribute) then Config.Shake.Low.Share else 1

	return at(os.clock(), built * projectile.hold_shake * steady)
end

return Shake
