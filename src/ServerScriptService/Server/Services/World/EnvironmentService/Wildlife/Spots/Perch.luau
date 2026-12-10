local Players = game:GetService("Players")

local Anchors = require("./Anchors")
local Habitat = require("../../Habitat")
local Rays = require("./Rays")
local Types = require("../../Types")

type Seat = Types.Seat
type Critter = Types.Critter

local Perch = {}

local UP = Vector3.yAxis

local function seatOn(part: BasePart, world: CFrame, character: Model?): Seat
	return { Part = part, Offset = part.CFrame:ToObjectSpace(world), Character = character }
end

local function onPlayer(critter: Critter, rng: Random): Seat?
	local perch = critter.Kind.Def.Perch
	local here = critter.Body.Position
	local choices = {}

	for _, player in Players:GetPlayers() do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")

		if not root or not root:IsA("BasePart") or (root.Position - here).Magnitude > perch.PlayerReach then continue end

		for _, spot in perch.Spots do
			local part = character:FindFirstChild(spot.Part)

			if part and part:IsA("BasePart") then
				table.insert(choices, { Part = part, Offset = spot.Offset, Character = character })
			end
		end
	end

	if #choices == 0 then return nil end

	local choice = choices[rng:NextInteger(1, #choices)]
	local yaw = CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0)

	return { Part = choice.Part, Offset = CFrame.new(choice.Offset) * yaw, Character = choice.Character }
end

local function topOf(critter: Critter, from: Vector3, angle: number): Seat?
	local perch = critter.Kind.Def.Perch
	local hit = Rays.Seat(critter.Kind.Def, from, Vector3.new(0, -20, 0))
	if not hit or hit.Normal.Y < perch.Slope then return nil end

	local up = hit.Normal
	local forward = Vector3.new(math.cos(angle), 0, math.sin(angle))
	local point = hit.Position + up * perch.Lift

	return seatOn(hit.Instance :: BasePart, CFrame.lookAt(point, point + forward, up), nil)
end

local function onFoliage(critter: Critter, rng: Random): Seat?
	local def = critter.Kind.Def
	local here = critter.Body.Position

	for _ = 1, 4 do
		local part = Anchors.Pick(def, rng, here, def.Perch.Reach)
		if not part then return nil end

		local top = part.Position + Vector3.new(0, part.Size.Y / 2 + 1, 0)
		local flat = Vector3.new(top.X - here.X, 0, top.Z - here.Z).Magnitude

		if flat <= def.Perch.Reach and top.Y - here.Y <= def.Perch.Climb then
			local seat = topOf(critter, top, rng:NextNumber(0, math.pi * 2))
			if seat then return seat end
		end
	end

	return nil
end

local function onTop(critter: Critter, rng: Random): Seat?
	local perch = critter.Kind.Def.Perch
	local here = critter.Body.Position

	for _ = 1, 4 do
		local angle = rng:NextNumber(0, math.pi * 2)
		local away = rng:NextNumber(0, perch.Reach)
		local seat = topOf(critter, here + Vector3.new(math.cos(angle) * away, 6, math.sin(angle) * away), angle * 3)
		if seat then return seat end
	end

	return nil
end

local function bark(critter: Critter, hit: RaycastResult?): Seat?
	local perch = critter.Kind.Def.Perch
	if not hit or math.abs(hit.Normal.Y) > 0.35 or not perch.BarkMaterials[hit.Material.Name] then return nil end

	local out = hit.Normal
	local climb = UP - out * UP:Dot(out)
	if climb.Magnitude < 1e-3 then return nil end

	local point = hit.Position + out * perch.Lift

	return seatOn(hit.Instance :: BasePart, CFrame.lookAt(point, point + climb.Unit, out), nil)
end

local function onBark(critter: Critter, rng: Random): Seat?
	local def = critter.Kind.Def
	local here = critter.Body.Position
	local trunks = {}

	for _, part in Rays.Solids(here, def.Perch.Reach) do
		if def.Perch.BarkMaterials[part.Material.Name] then
			table.insert(trunks, part)
		end
	end

	for _ = 1, math.min(#trunks, 3) do
		local trunk = table.remove(trunks, rng:NextInteger(1, #trunks))
		local half = trunk.Size.Y / 2
		local height = math.clamp(here.Y + rng:NextNumber(-1, 3), trunk.Position.Y - half * 0.8, trunk.Position.Y + half * 0.8)
		local target = Vector3.new(trunk.Position.X, height, trunk.Position.Z)
		local from = Vector3.new(here.X, height, here.Z)
		local seat = bark(critter, Rays.Seat(def, from, (target - from) * 1.2))

		if seat then return seat end
	end

	return nil
end

function Perch.Find(critter: Critter, rng: Random): Seat?
	local perch = critter.Kind.Def.Perch
	local seat: Seat? = nil

	if rng:NextNumber() < perch.Players then
		seat = onPlayer(critter, rng)
	end

	if not seat and rng:NextNumber() < perch.Bark then
		seat = onBark(critter, rng)
	end

	return seat or onFoliage(critter, rng) or onTop(critter, rng)
end

function Perch.Disturbed(critter: Critter): boolean
	local perch = critter.Kind.Def.Perch
	local seat = critter.Body.Seat
	if not seat or not seat.Part.Parent then return true end

	if seat.Part.AssemblyLinearVelocity.Magnitude > perch.Startle then return true end
	if seat.Character and not Habitat.Inside(seat.Part.Position) then return true end

	local here = critter.Body.Position

	for _, player in Players:GetPlayers() do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")

		if root and root:IsA("BasePart") and character ~= seat.Character
			and (root.Position - here).Magnitude <= perch.Shy
			and root.AssemblyLinearVelocity.Magnitude > perch.Startle * 0.6
		then
			return true
		end
	end

	return false
end

return Perch
