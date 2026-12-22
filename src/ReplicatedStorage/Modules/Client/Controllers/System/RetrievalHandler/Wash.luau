local Gusts = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Gusts")
local GustTypes = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Gusts/Types")

local Config = require("./Config")
local Downwash = require("./Downwash")
local Types = require("./Types")

local Wash = {}

local posted: { [number]: GustTypes.Gust } = {}

local function smooth(value: number): number
	local x = math.clamp(value, 0, 1)
	return x * x * (3 - 2 * x)
end

function Wash.Clear(id: number)
	posted[id] = nil
	Gusts.Clear(id)
end

function Wash.Remove(id: number)
	Wash.Clear(id)
	Downwash.Clear(id)
end

function Wash.Step(id: number, rig: Types.Rig, ground: number, eye: Vector3?)
	local wash = Config.Wash
	local heli = rig.Root.Position
	local below = Vector3.new(heli.X, ground, heli.Z)
	local amount = 1 - smooth((heli.Y - ground - wash.Full) / math.max(wash.None - wash.Full, 1e-3))

	if amount <= 0 or not eye or (eye - below).Magnitude > wash.Reach then
		Wash.Clear(id)
		Downwash.Step(id, rig.Rotors, 0, os.clock())
		return
	end

	Downwash.Step(id, rig.Rotors, amount, os.clock())

	local gust = posted[id]

	if not gust then
		gust = { Position = below, Radius = wash.Radius, Strength = 0, Height = wash.Height, Flicker = wash.Flicker }
		posted[id] = gust
		Gusts.Set(id, gust)
	end

	gust.Position = below
	gust.Strength = amount * wash.Strength
end

return Wash
