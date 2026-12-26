--[[@
	**Impact**: what a shot does to the world where it strikes, on every client
	- **By surface** (`ProjectileLibrary/Surfaces`): chips of it, dust in its own colour, or sparks, thrown back along the way the shot came
	- **By speed and weight:** a slow or skipping shot throws less; the projectile's look scales it (`Impact.Scale`)
	- **Sound:** the look's `Impact.Sound` for that surface, at a slightly different pitch each time
]]
local Puffs = require("../../../Effects/Puffs")
local SoundService = require("../../../Effects/SoundService")
local ProjectileLibrary = require("@game/ReplicatedStorage/Libraries/ProjectileLibrary")

local Config = require("../Config")
local Chips = require("./Chips")
local Pool = require("./Pool")

type Burst = { Part: BasePart, Flat: Attachment, Puffs: { Puffs.Puff } }

local Impact = {}

local random = Random.new()
local bursts: { [string]: { Burst } } = {}

local function make(surface: ProjectileLibrary.Surface): Burst
	local part = Instance.new("Part")
	part.Name = "ShotImpact"
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Transparency = 1
	part.Size = Vector3.one * 0.1

	local at = Instance.new("Attachment")
	at.Parent = part

	local flat = Instance.new("Attachment")
	flat.Parent = part

	return { Part = part, Flat = flat, Puffs = Puffs.Make(surface.Puffs, at, flat) }
end

local function burst(kind: string, surface: ProjectileLibrary.Surface, point: Vector3, normal: Vector3, away: Vector3, look: Color3, share: number, into: Instance)
	if #surface.Puffs == 0 then return end

	local free = bursts[kind] or {}
	bursts[kind] = free

	local made = table.remove(free) or make(surface)

	made.Part.CFrame = CFrame.lookAlong(point, away)
	made.Flat.WorldCFrame = CFrame.lookAlong(point, normal)
	made.Part.Parent = into
	Puffs.Tint(made.Puffs, look)
	Puffs.Emit(made.Puffs, share)

	task.delay(Puffs.Longest(surface.Puffs), function()
		made.Part.Parent = nil
		table.insert(free, made)
	end)
end

local function heard(look: ProjectileLibrary.Look, surface: ProjectileLibrary.Surface, point: Vector3, into: number)
	local settings = look.Impact
	local least = settings.Quiet
	local share = math.clamp(into / settings.Full, 0, 1)

	SoundService:TryPlay(surface.Heard or `{settings.Sound}.{surface.Sound}`, {
		Position = point,
		PlaybackSpeed = random:NextNumber(settings.Pitch.Min, settings.Pitch.Max),
		Gain = settings.Gain * (least + (1 - least) * share),
	})
end

function Impact.Strike(look: ProjectileLibrary.Look, result: RaycastResult, velocity: Vector3)
	local kind = ProjectileLibrary.KindOf(result)
	local surface = ProjectileLibrary.Surface(result)
	local into = math.abs(velocity:Dot(result.Normal))
	local share = math.clamp(into / Config.Impact.Full, Config.Impact.Least, 1)

	heard(look, surface, result.Position, into)

	if (workspace.CurrentCamera.CFrame.Position - result.Position).Magnitude > Config.Impact.Range then return end

	local Ground = require("@game/ReplicatedStorage/Modules/Client/Controllers/Character/FootstepHandler/Surface/Ground")
	local seen, paint = Ground.Look(result)
	local back = velocity - result.Normal * (2 * velocity:Dot(result.Normal))
	local away = (result.Normal * Config.Impact.Lift + (if back.Magnitude > 1e-3 then back.Unit else result.Normal)).Unit
	local scale = look.Impact.Scale * share

	burst(kind, surface, result.Position + result.Normal * 0.05, result.Normal, away, seen, scale, Pool.Folder())

	if surface.Chips then
		for _, chips in surface.Chips do
			Chips.Throw(chips, result, away, scale, paint, Pool.Folder())
		end
	end
end

return Impact
