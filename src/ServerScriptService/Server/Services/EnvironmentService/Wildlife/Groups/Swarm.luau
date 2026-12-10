local Players = game:GetService("Players")

local EnvironmentLibrary = require("@game/ReplicatedStorage/Libraries/EnvironmentLibrary")

local Anchors = require("../Spots/Anchors")
local Habitat = require("../../Habitat")
local Critter = require("../Critter")
local Rays = require("../Spots/Rays")
local Types = require("../../Types")

type Kind = Types.Kind
type Group = Types.Group
type Critter = Types.Critter
type Seat = Types.Seat
type Swarming = Types.Swarming

local Flight = EnvironmentLibrary.Flight
local between = Critter.Between

local Swarm = {}

local FACES = { Vector3.xAxis, -Vector3.xAxis, Vector3.zAxis, -Vector3.zAxis, Vector3.yAxis }

local function weighted(rng: Random, weights: { [string]: number }): string?
	local total = 0
	local last = nil

	for _, weight in weights do
		total += weight
	end

	local roll = rng:NextNumber(0, total)

	for name, weight in weights do
		last = name
		roll -= weight

		if roll <= 0 then
			return name
		end
	end

	return last
end

local function alive(character: Model?): (Humanoid?, BasePart?)
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not humanoid or humanoid.Health <= 0 or not root or not root:IsA("BasePart") then return nil, nil end

	return humanoid, root
end

local function ended(def: any, character: Model): boolean
	for _, status in def.Swarm.Ends do
		if character:GetAttribute(status) then return true end
	end

	return false
end

local function hunted(kind: Kind, player: Player): boolean
	for group in kind.Groups do
		if group.Swarm and group.Swarm.Player == player then return true end
	end

	return false
end

function Swarm.SeatOn(character: Model, def: any, rng: Random): Seat?
	local name = weighted(rng, def.Swarm.Parts)
	local part = name and character:FindFirstChild(name)
	if not part or not part:IsA("BasePart") then return nil end

	local half = part.Size / 2
	local normal = FACES[rng:NextInteger(1, #FACES)]
	local across = Vector3.one - Vector3.new(math.abs(normal.X), math.abs(normal.Y), math.abs(normal.Z))
	local spread = Vector3.new(rng:NextNumber(-0.8, 0.8), rng:NextNumber(-0.8, 0.8), rng:NextNumber(-0.8, 0.8))
	local point = normal * half + spread * half * across + normal * def.Perch.Lift
	local tangent = if math.abs(normal.Y) > 0.5 then Vector3.xAxis else Vector3.yAxis
	local side = normal:Cross(tangent)
	local angle = rng:NextNumber(0, math.pi * 2)
	local forward = tangent * math.cos(angle) + side * math.sin(angle)

	return { Part = part, Offset = CFrame.lookAt(point, point + forward, normal), Character = character }
end

function Swarm.Pick(kind: Kind, only: Player?): (Player?, Vector3?)
	local def, rng = kind.Def, kind.Rng
	local swarm = def.Swarm
	if not swarm then return nil, nil end

	local choices = {}

	for _, player in if only then { only } else Players:GetPlayers() do
		local character = player.Character
		local _, root = alive(character)

		if root and character and not ended(def, character) and not hunted(kind, player)
			and Habitat.Inside(root.Position) and Anchors.Pick(def, rng, root.Position, def.SpawnFar)
		then
			table.insert(choices, { Player = player, Root = root })
		end
	end

	if #choices == 0 then return nil, nil end

	local choice = choices[rng:NextInteger(1, #choices)]
	local root = choice.Root
	local look = root.CFrame.LookVector * Vector3.new(1, 0, 1)
	look = if look.Magnitude > 1e-3 then look.Unit else Vector3.zAxis

	for _ = 1, def.SpawnTries do
		local yaw = math.rad(rng:NextNumber(-swarm.Ahead, swarm.Ahead))
		local point = root.Position + CFrame.Angles(0, yaw, 0):VectorToWorldSpace(look) * between(rng, swarm.From)
		local ground = Rays.Ground(def, point.X, point.Z, root.Position.Y)

		if ground and ground - root.Position.Y <= def.Flight.Climb and root.Position.Y - ground <= def.Flight.Drop and Habitat.Inside(point) then
			return choice.Player, Vector3.new(point.X, ground + def.Flight.Height.Max + 1, point.Z)
		end
	end

	return nil, nil
end

function Swarm.New(kind: Kind, player: Player, now: number): Swarming?
	local swarm = kind.Def.Swarm
	local character = player.Character
	local humanoid = alive(character)
	if not swarm or not character or not humanoid then return nil end

	return {
		Player = player,
		Character = character,
		Humanoid = humanoid,
		EndsAt = now + between(kind.Rng, swarm.Last),
		BiteAt = now + swarm.Bite,
		Bitten = 0,
	}
end

local function shakeOff(critter: Critter, now: number)
	local def, rng = critter.Kind.Def, critter.Kind.Rng
	local away = Vector3.new(rng:NextNumber(-1, 1), rng:NextNumber(0.6, 1.2), rng:NextNumber(-1, 1)).Unit

	Critter.TakeOff(critter, critter.Body.Position + away * 6, def.Swarm.Speed * 0.5)
	critter.ShakenUntil = now + between(rng, def.Swarm.Return)
end

function Swarm.Think(critter: Critter, now: number)
	local state = critter.Group.Swarm
	if not state then return end

	local def, rng, body = critter.Kind.Def, critter.Kind.Rng, critter.Body
	local swarm = def.Swarm

	if critter.State == "Sit" then
		if body.Seat then
			local root = state.Character:FindFirstChild("HumanoidRootPart")

			if root and root:IsA("BasePart") and root.AssemblyLinearVelocity.Magnitude > swarm.Shake and rng:NextNumber() < swarm.ShakeShare then
				shakeOff(critter, now)
			end

			return
		end

		critter.State = "Fly"
	elseif critter.State == "Land" then
		if body.Sitting then
			critter.State = "Sit"
			return
		end

		if body.Seat and now < critter.GiveUpAt then return end

		critter.State = "Fly"
		body.Seat = nil
	end

	if now < critter.ShakenUntil then return end

	if not body.Follow then
		local seat = Swarm.SeatOn(state.Character, def, rng)

		if seat then
			Critter.Chase(critter, seat, swarm.Speed)
		end

		return
	end

	local at = Flight.SeatAt(body.Follow)

	if at and (at.Position - body.Position).Magnitude <= swarm.Reach then
		Critter.Sit(critter, body.Follow, swarm.Speed, now, true)
	end
end

function Swarm.Step(group: Group, now: number): boolean
	local state = group.Swarm
	if not state then return false end

	local def = group.Kind.Def
	local swarm = def.Swarm
	local character, humanoid = state.Character, state.Humanoid

	if now >= state.EndsAt or not state.Player.Parent or state.Player.Character ~= character then return false end
	if humanoid.Health <= 0 or not character.Parent or ended(def, character) then return false end
	if not Habitat.Inside(character:GetPivot().Position) then return false end
	if now < state.BiteAt then return true end

	state.BiteAt = now + swarm.Bite

	local sitting = 0

	for critter in group.Critters do
		local seat = critter.Body.Seat

		if critter.Body.Sitting and seat and seat.Character == character then
			sitting += 1
		end
	end

	local damage = math.min(sitting * swarm.Damage, swarm.MostBite)

	if damage > 0 then
		humanoid:TakeDamage(damage)
		state.Bitten += damage
	end

	return true
end

function Swarm.Disperse(group: Group, now: number)
	local def, rng = group.Kind.Def, group.Kind.Rng
	local swarm = def.Swarm

	group.Swarm = nil
	group.Leaving = true

	for critter in group.Critters do
		local angle = rng:NextNumber(0, math.pi * 2)
		local away = Vector3.new(math.cos(angle) * swarm.Scatter, rng:NextNumber(2, 6), math.sin(angle) * swarm.Scatter)

		Critter.TakeOff(critter, critter.Body.Position + away, def.Flight.Speed * 2)
		Critter.Leave(critter, now, between(rng, swarm.ScatterTime))
	end
end

function Swarm.Swat(kind: Kind, attacker: Model, now: number)
	local swarm = kind.Def.Swarm
	if not swarm then return end

	for group in kind.Groups do
		if not group.Swarm or group.Swarm.Character ~= attacker then continue end

		for critter in group.Critters do
			if critter.State == "Sit" and kind.Rng:NextNumber() < swarm.Swat then
				shakeOff(critter, now)
			end
		end
	end
end

return Swarm
