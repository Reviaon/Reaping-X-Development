local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Jloader = require(ReplicatedStorage:WaitForChild("JLoader"))

local EnvironmentLibrary = require("@game/ReplicatedStorage/Libraries/EnvironmentLibrary")
local EnvironmentTypes = require("@game/ReplicatedStorage/Libraries/EnvironmentLibrary/Types")
local Floors = require("@game/ReplicatedStorage/Modules/Client/Controllers/Character/FootstepHandler/Surface/Ground")

local Field = require("../Foliage/Grass/Field")
local Config = require("./Config")
local Probe = require("./Probe")
local Shelters = require("./Shelters")
local Types = require("./Types")

local Carried = {}

local rng = Random.new()
local live: { Types.Bit } = {}
local idle: { Types.Piece } = {}
local credits: { [string]: number } = {}
local counts: { [any]: number } = {}
local kinds: { [string]: EnvironmentTypes.Carried } = {}
local called: { [any]: string } = {}
local parts: { BasePart } = {}
local frames: { CFrame } = {}

for _, name in EnvironmentLibrary.CarriedKinds() do
	kinds[name] = EnvironmentLibrary.Carried(name) :: EnvironmentTypes.Carried
	called[kinds[name]] = name
end

local function pick(range: NumberRange): number
	return rng:NextNumber(range.Min, range.Max)
end

local function roll(): Vector3
	return Vector3.new(rng:NextNumber(-1, 1), rng:NextNumber(-1, 1), rng:NextNumber(-1, 1))
end

local function across(heading: Vector3): Vector3
	return Vector3.new(-heading.Z, 0, heading.X)
end

local function build(): Types.Piece
	local part = Probe.Host("Carried")
	local decals = {}

	for _, face in { Enum.NormalId.Top, Enum.NormalId.Bottom } do
		local decal = Instance.new("Decal")
		decal.Face = face
		decal.Parent = part
		table.insert(decals, decal)
	end

	return { Part = part, Decals = decals }
end

local function painted(color: Color3): Color3?
	local _, strong, bright = color:ToHSV()

	return if strong > 0.15 and bright > 0.15 then color else nil
end

local function drift(air: Types.Air, def: EnvironmentTypes.Carried): Vector3?
	local floor = Probe.Spot(air, Config.Carried.Spots, def.Calm, rng)
	if not floor or floor.Wet then return nil end

	local at = floor.Position + Vector3.new(0, pick(def.Aloft :: NumberRange), 0)

	return if Probe.Roofed(at) then nil else at
end

local function adrift(name: string): boolean
	local arena = EnvironmentLibrary.Arena(workspace:GetAttribute(EnvironmentLibrary.Attributes.Arena))
	local blown = arena and arena.Adrift

	return blown ~= nil and kinds[name].Aloft ~= nil and table.find(blown, name) ~= nil
end

local function tuft(at: Vector3): any
	local reach = Config.Carried.Tuft
	local tallest = nil

	Field.Each(at, reach, function(blade)
		local off = blade.Base - at
		if off.X * off.X + off.Z * off.Z > reach * reach or math.abs(off.Y) > reach then return end

		if not tallest or blade.Size.Y > tallest.Size.Y then
			tallest = blade
		end
	end)

	return tallest
end

local function kick(air: Types.Air, def: EnvironmentTypes.Carried): (Vector3?, Color3?)
	local floor = Probe.Spot(air, Config.Carried.Kicked, def.Calm, rng)
	if not floor or floor.Wet then return nil, nil end

	local standing = def.Tufts and tuft(floor.Position)
	if not standing and not (def.Ground :: { [Enum.Material]: boolean })[floor.Hit.Material] then return nil, nil end

	local at = floor.Position + Vector3.new(0, def.Lift + (if standing then standing.Size.Y * (def.Tufts :: number) else 0), 0)
	if def.Open and Probe.Roofed(at) then return nil, nil end

	if standing then return at, nil end

	local look = Floors.Look(floor.Hit)

	return at, painted(look)
end

local function pull(air: Types.Air, def: EnvironmentTypes.Carried): (Vector3?, Color3?)
	local from = def.From
	if not from then return nil, nil end

	local spots = Config.Carried.Spots
	local near = Probe.Ahead(air, spots, rng) - air.Heading * spots.Near + Vector3.new(0, pick(Config.Carried.Level), 0)
	local source = Jloader.GlobalFunctions.WindShake.Near(near, from[rng:NextInteger(1, #from)], rng)
	if not source then return nil, nil end

	local at = source.CFrame * (roll() * source.Size * 0.4) + Vector3.new(0, def.Lift, 0)
	if (at - air.Eye).Magnitude > spots.Far * 1.4 or not Probe.Gusty(at, air, def.Calm, rng) then return nil, nil end
	if def.Open and Probe.Roofed(at) then return nil, nil end

	return at, painted(source.Color)
end

local function paint(piece: Types.Piece, def: EnvironmentTypes.Carried, color: Color3?)
	local image = def.Images[rng:NextInteger(1, #def.Images)]
	local own = color or def.Colors[rng:NextInteger(1, #def.Colors)]
	local tint = if def.Sunlit then own:Lerp(def.Sunlit.Color, def.Sunlit.Share) else own
	local shade = rng:NextNumber(0.85, 1.1)
	local size = pick(def.Size)

	piece.Part.Size = Vector3.new(size, Config.Carried.Thickness, size)

	for _, decal in piece.Decals do
		decal.Texture = image
		decal.Color3 = Color3.new(math.min(tint.R * shade, 1), math.min(tint.G * shade, 1), math.min(tint.B * shade, 1))
		decal.Transparency = 1
	end
end

local function start(air: Types.Air, def: EnvironmentTypes.Carried, at: Vector3, color: Color3?)
	local piece = table.remove(idle) or build()

	paint(piece, def, color)
	piece.Part.Parent = Probe.Home()

	table.insert(live, {
		Piece = piece,
		Position = at,
		Velocity = air.Heading * air.Speed * 0.5 + Vector3.new(0, if def.Lift > 0 then def.Loft * rng:NextNumber(0.6, 1) else 0, 0),
		Spin = roll() * def.Spin,
		Turn = roll() * math.pi,
		Floor = nil,
		Wet = false,
		Look = 0,
		Age = 0,
		Life = pick(def.Life),
		Rest = nil,
		Fade = 0,
		Seed = rng:NextNumber(0, 200),
		Def = def,
	})

	counts[def] = (counts[def] or 0) + 1
end

local function release(air: Types.Air, def: EnvironmentTypes.Carried, loose: boolean)
	local blown = loose and rng:NextNumber() < Config.Carried.Adrift

	for _ = 1, if blown or def.Ground then 1 else Config.Carried.Spots.Tries do
		local at: Vector3?, color: Color3? = nil, nil

		if blown then
			at = drift(air, def)
		elseif def.Ground then
			at, color = kick(air, def)
		else
			at, color = pull(air, def)
		end

		if not at or Shelters.Bars(called[def], at) then continue end

		for _ = 1, if def.Burst then math.round(pick(def.Burst)) else 1 do
			start(air, def, at, color)
			at += Vector3.new(rng:NextNumber(-1.2, 1.2), rng:NextNumber(0, 0.6), rng:NextNumber(-1.2, 1.2))
		end

		return
	end
end

local function look(bit: Types.Bit)
	local floor = Probe.Floor(bit.Position + Vector3.new(0, 1.5, 0), Config.Route.Down)

	bit.Look = Config.Carried.Check
	bit.Floor = if floor then floor.Position.Y + 0.08 else nil
	bit.Wet = floor ~= nil and floor.Wet

	if Shelters.Bars(called[bit.Def], bit.Position) then
		bit.Life = 0
	end

	local flat = Vector3.new(bit.Velocity.X, 0, bit.Velocity.Z)

	if flat.Magnitude > 1 and Probe.Cast(bit.Position, flat * Config.Carried.Check * 1.5) then
		bit.Velocity = Vector3.new(-flat.X * 0.15, bit.Velocity.Y, -flat.Z * 0.15)
	end
end

local function lie(bit: Types.Bit, air: Types.Air, front: number, delta: number)
	local def: EnvironmentTypes.Carried = bit.Def

	if bit.Wet then
		bit.Position += air.Heading * air.Speed * 0.12 * delta
	elseif front > def.Relift and rng:NextNumber() < delta * 1.5 then
		bit.Rest = nil
		bit.Velocity = air.Heading * air.Speed + Vector3.new(0, def.Loft, 0)
		return
	end

	bit.Rest = (bit.Rest :: number) + delta
end

local function fly(bit: Types.Bit, air: Types.Air, front: number, delta: number)
	local def: EnvironmentTypes.Carried = bit.Def
	local wobble = math.noise(bit.Age * 0.9, bit.Seed)
	local rise = math.noise(bit.Seed, bit.Age * 0.7)
	local pace = air.Speed * (0.8 + 1.7 * front)
	local want = air.Heading * pace
		+ across(air.Heading) * wobble * pace * 0.9
		+ Vector3.new(0, (front * 1.4 + rise * 2 - 1) * def.Fall, 0)
	local floor = bit.Floor

	bit.Velocity += (want - bit.Velocity) * (1 - math.exp(-delta * 2.2))
	bit.Position += bit.Velocity * delta
	bit.Turn += bit.Spin * (0.35 + bit.Velocity.Magnitude / 14) * delta

	if floor and bit.Position.Y <= floor then
		bit.Position = Vector3.new(bit.Position.X, floor, bit.Position.Z)
		bit.Rest = 0
	end
end

local function step(bit: Types.Bit, air: Types.Air, delta: number): boolean
	local def: EnvironmentTypes.Carried = bit.Def
	local front = Jloader.GlobalFunctions.WindFronts.At(bit.Position.X, bit.Position.Z, air.Clock)

	bit.Age += delta
	bit.Look -= delta

	if bit.Rest then
		lie(bit, air, front, delta)
	else
		if bit.Look <= 0 then
			look(bit)
		end

		fly(bit, air, front, delta)
	end

	local going = bit.Age > bit.Life
		or (bit.Rest ~= nil and bit.Rest > def.Stay)
		or (bit.Position - air.Eye).Magnitude > Config.Carried.Spots.Far * 2
	local fade = math.clamp(bit.Fade + (if going then -delta / 0.7 else delta / 0.25), 0, 1)

	if fade ~= bit.Fade then
		bit.Fade = fade

		for _, decal in bit.Piece.Decals do
			decal.Transparency = 1 - fade
		end
	end

	table.insert(parts, bit.Piece.Part)
	table.insert(frames, CFrame.new(bit.Position) * (if bit.Rest then CFrame.Angles(0, bit.Turn.Y, 0) else CFrame.Angles(bit.Turn.X, bit.Turn.Y, bit.Turn.Z)))

	return not going or fade > 0
end

function Carried.Step(air: Types.Air, delta: number, blowing: boolean)
	table.clear(parts)
	table.clear(frames)

	for index = #live, 1, -1 do
		local bit = live[index]

		if not step(bit, air, delta) then
			bit.Piece.Part.Parent = nil
			table.insert(idle, bit.Piece)
			counts[bit.Def] -= 1
			live[index] = live[#live]
			live[#live] = nil
		end
	end

	if #parts > 0 then
		workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end

	if not blowing then return end

	for name, def in kinds do
		local credit = math.min((credits[name] or 0) + def.Rate * air.Pace * delta, 2)

		if credit >= 1 then
			credit -= 1

			if (counts[def] or 0) < def.Most then
				release(air, def, adrift(name))
			end
		end

		credits[name] = credit
	end
end

function Carried.Images(): { string }
	local list = {}

	for _, def in kinds do
		for _, image in def.Images do
			table.insert(list, image)
		end
	end

	return list
end

function Carried.Count(): number
	return #live
end

return Carried
