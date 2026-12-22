local Flames = require("../../../Effects/Flames")
local SoundService = require("../../../Effects/SoundService")
local Config = require("../Config")

export type Flame = Flames.Flame

local Burn = {}

function Burn.Seat(tip: CFrame): CFrame
	return tip * CFrame.new(-Config.Burn.Back, 0, 0)
end

function Burn.Begin(part: BasePart, tip: CFrame, caught: boolean): Flame?
	local flame = Flames.Take("Arrow", part, Burn.Seat(tip))

	if flame then
		Flames.Stream(flame)
	end

	if flame and caught then
		Flames.Catch(flame)
	end

	return flame
end

function Burn.Settle(flame: Flame, point: Vector3)
	Flames.Leave(flame, point, Config.Burn.Settle)
	Flames.Catch(flame)
end

function Burn.Lodge(flame: Flame)
	Flames.Last(flame, Config.Burn.Lodge)
end

function Burn.Hiss(point: Vector3)
	SoundService:TryPlay(Config.Burn.Sound, { Position = point })
end

function Burn.End(flame: Flame)
	Flames.Drop(flame, true)
end

return Burn
