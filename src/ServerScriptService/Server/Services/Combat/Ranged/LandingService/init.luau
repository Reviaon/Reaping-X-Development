--[[@
	**LandingService**: follows a shot to where it lands, and leaves a real pickup there
	- **Anything** can be left: a shot's `Drop` names a `PickupService` kind, an item and its details. Arrows (`QuiverService`) and thrown weapons (`RangedService/Spend`) both land here
	- **`Track`** follows the shot through the world (`Flight`), then leaves its drop where it hit (`Drops`)
	- **Into water** it glides on, floats back up, and its drop lies on the surface where it comes up (`ProjectileService.Surfacing`, shared with every client's copy)
		- A shot that `Rebounds` (a rock) sinks to the bed instead
	- **On level ground** one that `Rebounds` lies where it stops, at once, exactly as every client's copy does (`World/Lay`)
	- **`Lodge`** is for a shot that hit a body: its drop falls beside them when they die, or after its `LodgeTime`
	- **`Forget`** leaves nothing for a shot after all, taking back whatever it already left
	- **`Pin`** sticks an impaling throw's drop into the wall its victim was carried into (`RangedService/Pin`); it stays until picked up, or falls after its `LodgeTime` when too high to reach
	- **`Struck`** fires with the place as a shot meets the ground, or the water (true)
	- **`Kept`** drops are never lost
	  - Stuck too high to reach, they fall after their `LodgeTime`
	  - Landing nowhere, or with no ground below, they fall where they were launched from
]]
local Jloader = require("@game/ReplicatedStorage/JLoader")
local ProjectileService = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Combat/ProjectileService")

local Config = require("@self/Config")
local Drops = require("@self/Drops")
local Flight = require("@self/Flight")
local Types = require("@self/Types")

local LandingService = Jloader.CreateService({ Name = script.Name, Signals = { Basic = { "Struck" } } })

local function strike(shot: Types.Shot, at: number, position: Vector3, water: boolean)
	task.delay(math.max(shot.FiredAt + at - workspace:GetServerTimeNow(), 0), function()
		if not shot.Lodged then
			LandingService.Struck:Fire(position, water)
		end
	end)
end

local function lodgeTime(drop: Types.Drop): number
	return drop.LodgeTime or Config.LodgeTime
end

function LandingService:Track(shot: Types.Shot, drop: Types.Drop)
	shot.Drop = drop

	local result, at, entry = Flight.Find(shot)

	if entry then
		strike(shot, at, entry, true)

		local velocity = ProjectileService.VelocityAt(shot, at)
		local wait = math.max(shot.FiredAt + at - workspace:GetServerTimeNow(), 0)

		if shot.Rebounds then
			task.delay(wait, Drops.Sink, shot, entry, velocity)
			return
		end

		local surfacing, point, heading = ProjectileService.Surfacing(entry, velocity)

		task.delay(wait + surfacing, function()
			if not shot.Lodged then
				Drops.Float(shot, point, heading)
			end
		end)

		return
	end

	if result and not (shot.Rebounds and shot.Skips) then
		strike(shot, at, result.Position, false)
	end

	if not result and not drop.Kept then return end

	if result and shot.Rebounds then
		task.delay(math.max(shot.FiredAt + at - workspace:GetServerTimeNow(), 0), function()
			if shot.Lodged then return end

			if ProjectileService.Rests(result) then
				Drops.Rest(shot, result, ProjectileService.VelocityAt(shot, at))
			else
				Drops.FallFrom(shot, result)
			end
		end)

		return
	end

	local high = drop.Kept == true and result ~= nil and Drops.High(result)
	local remaining = shot.FiredAt + at - workspace:GetServerTimeNow()
	local pause = math.max(remaining, 0) + (if high then lodgeTime(drop) else Config.Settle)

	task.delay(pause, function()
		if shot.Lodged then return end

		if not result then
			Drops.Fall(shot, shot.Origin)
		elseif high then
			Drops.FallFrom(shot, result)
		else
			Drops.Stick(shot, result, at)
		end
	end)
end

function LandingService:Lodge(shot: Types.Shot, victim: Model)
	local drop = shot.Drop
	if not drop or shot.Lodged or shot.Taken then return end

	shot.Lodged = true
	Drops.Remove(shot)

	local root = victim:FindFirstChild("HumanoidRootPart")
	local humanoid = victim:FindFirstChildOfClass("Humanoid")

	if not root or not root:IsA("BasePart") or not humanoid then
		Drops.Fall(shot, shot.Origin)
		return
	end

	local fallen = false

	local function fall()
		if fallen or shot.Pinned then return end
		fallen = true

		Drops.Fall(shot, root.Position, Config.Scatter)
	end

	task.delay(lodgeTime(drop), fall)

	if humanoid.Health <= 0 then
		task.delay(Config.DeathDelay, fall)
	else
		humanoid.Died:Once(function()
			task.delay(Config.DeathDelay, fall)
		end)
	end
end

function LandingService:Forget(shot: Types.Shot)
	shot.Lodged = true
	Drops.Remove(shot)
end

function LandingService:Pin(shot: Types.Shot, result: RaycastResult, direction: Vector3): PVInstance?
	local drop = shot.Drop
	if not drop or shot.Taken then return nil end

	shot.Pinned = true

	local instance = Drops.Pin(shot, result, direction)

	if instance and Drops.High(result) then
		task.delay(lodgeTime(drop), function()
			if Drops.Lying(shot) == instance then
				Drops.FallFrom(shot, result)
			end
		end)
	end

	return instance
end

return LandingService
