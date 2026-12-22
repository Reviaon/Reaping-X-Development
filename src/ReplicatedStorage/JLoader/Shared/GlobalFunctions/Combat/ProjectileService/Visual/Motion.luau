--[[@
	**Motion**: how a projectile turns in the air, on top of the path it follows
	- **Sway:** it fishtails as it leaves, then settles
	- **Spin:** it rolls about its own length
	- **Tumble:** it goes end over end, in whole turns timed to `Landing`, so it always meets what it hits point first. One turned aside tumbles too (`Config.Tumble`)
	- **`Quiver`** is the shake it keeps for a moment once it sticks, about where it went in
	- **Only its model turns.** Its tip's path, what it hits and where it lands stay the shot's own
]]
local ProjectileLibrary = require("@game/ReplicatedStorage/Libraries/ProjectileLibrary")

local Config = require("../Config")
local Types = require("../Types")

local Motion = {}

local FULL = math.pi * 2
local STILL = 0.02

local random = Random.new()

function Motion.Body(part: BasePart, tip: CFrame): Types.Body
	return { Tip = tip, Rest = tip:Inverse(), Length = math.max(part.Size.X, part.Size.Y, part.Size.Z) }
end

function Motion.Begin(look: ProjectileLibrary.Look, body: Types.Body, glanced: boolean, landing: number): Types.Motion
	local settings = look.Motion
	local over = if glanced then math.min(landing, Config.Tumble.Time) else landing
	local turns = if glanced then math.round(Config.Tumble.Turns * over / Config.Tumble.Time) else math.round(settings.Tumble * landing)

	return {
		Body = body,
		Pivot = body.Length * settings.Balance,
		Spin = settings.Spin * FULL * (if random:NextNumber() < 0.5 then -1 else 1),
		Roll = random:NextNumber(0, FULL),
		Turns = turns * FULL,
		Over = math.max(over, 1e-3),
		Eased = glanced,
		Sway = if glanced then nil else settings.Sway,
		Across = random:NextNumber(0, FULL),
	}
end

local function sway(settings: Types.Sway, across: number, t: number): CFrame
	local angle = math.rad(settings.Angle) * math.exp(-t / settings.Settle) * math.sin(FULL * settings.Rate * t)
	return CFrame.Angles(0, angle * math.cos(across), angle * math.sin(across))
end

function Motion.Frame(motion: Types.Motion, t: number, facing: CFrame): CFrame
	local turn = CFrame.identity

	if motion.Turns > 0 and t < motion.Over then
		local share = t / motion.Over
		turn = CFrame.Angles(0, 0, -motion.Turns * (if motion.Eased then 1 - (1 - share) ^ 2 else share))
	end

	if motion.Sway and motion.Sway.Angle > 0 then
		turn = sway(motion.Sway, motion.Across, t) * turn
	end

	return facing * CFrame.new(-motion.Pivot, 0, 0) * turn * CFrame.Angles(motion.Roll + motion.Spin * t, 0, 0) * CFrame.new(motion.Pivot, 0, 0) * motion.Body.Rest
end

function Motion.Quiver(settings: Types.Sway, strength: number, body: Types.Body, depth: number): (t: number) -> CFrame?
	local at = body.Tip * CFrame.new(-depth, 0, 0)
	local back = at:Inverse()
	local across = random:NextNumber(0, FULL)
	local shaken = { Angle = settings.Angle * strength, Rate = settings.Rate, Settle = settings.Settle }

	return function(t: number): CFrame?
		if math.exp(-t / settings.Settle) < STILL then return nil end
		return at * sway(shaken, across, t) * back
	end
end

return Motion
