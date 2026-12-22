local Carrier = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Carrier")
local Gusts = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Gusts")
local GustTypes = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Gusts/Types")

local Config = require("./Config")
local Downwash = require("./Downwash")
local Types = require("./Types")

local Wash = {}

local posted: { [number]: GustTypes.Gust } = {}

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
	local amount = Carrier.Wash(heli.Y - ground)

	if amount <= 0 or not eye or (eye - below).Magnitude > wash.Reach then
		Wash.Clear(id)
		Downwash.Step(id, rig.Rotors, 0, os.clock())
		return
	end

	Downwash.Step(id, rig.Rotors, amount, os.clock())

	local gust = posted[id]

	if not gust then
		gust = { Position = below, Radius = Carrier.Config.Wash.Radius, Strength = 0, Height = Carrier.Config.Wash.Height, Flicker = wash.Flicker }
		posted[id] = gust
		Gusts.Set(id, gust)
	end

	gust.Position = below
	gust.Strength = amount * wash.Strength
end

return Wash
