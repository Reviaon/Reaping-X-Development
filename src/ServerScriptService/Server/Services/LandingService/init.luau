--[[@
	**LandingService**: follows a shot to where it lands, and leaves a real pickup there
	- **Anything** can be left: a shot's `Drop` names a `PickupService` kind, an item and its details. Arrows (`QuiverService`) and thrown weapons (`RangedService/Spend`) both land here
	- **`Track`** follows the shot through the world (`Flight`), then leaves its drop where it hit (`Drops`)
	- **Into water** it sinks: its drop lies on the bottom below where it went in, after `Sink`
	- **`Lodge`** is for a shot that hit a body: its drop falls beside them when they die, or after its `LodgeTime`
	- **`Kept`** drops are never lost
	  - Stuck too high to reach, they fall after their `LodgeTime`
	  - Landing nowhere, or with no ground below, they fall where they were launched from
]]
local Jloader = require("@game/ReplicatedStorage/JLoader")

local Config = require("@self/Config")
local Drops = require("@self/Drops")
local Flight = require("@self/Flight")
local Types = require("@self/Types")

local LandingService = Jloader.CreateService({ Name = script.Name })

local function lodgeTime(drop: Types.Drop): number
	return drop.LodgeTime or Config.LodgeTime
end

function LandingService:Track(shot: Types.Shot, drop: Types.Drop)
	shot.Drop = drop

	local result, at, entry = Flight.Find(shot)

	if entry then
		task.delay(math.max(shot.FiredAt + at - workspace:GetServerTimeNow(), 0) + Config.Sink, function()
			if not shot.Lodged then
				Drops.Fall(shot, entry)
			end
		end)

		return
	end

	if not result and not drop.Kept then return end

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
		if fallen then return end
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

return LandingService
