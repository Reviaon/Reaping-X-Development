--[[@
	**QuiverService**: players' quivers, the arrows in them, and the spent arrows they pick back up
	- **Worn** (`Wear`) while the player has a weapon with `projectile.quiver` anywhere on them, held or stowed (`Owned`)
	- **Counted here** (`Ammo`), published as attributes that `AmmoService` reads
	  - A life starts with a full quiver and one arrow on the string; losing and regaining the bow, or morphing, keeps the count
	  - `Loose` spends the arrow on the string; a shot without one is refused
	  - `Phase` moves one from the quiver to the string when a reload finishes; a cancelled reload takes nothing
	- **Landing:** `Track` follows each shot through the world (`Landing`) and leaves a real arrow where it lands (`Pickups`)
	  - Each client drops its own copy of that arrow once the real one reaches it (`QuiverHandler`)
	  - An arrow that hit a body (`Lodge`) falls to the ground beside them when they die, or after `LodgeTime`
	- **Picking up** goes through `PickupService`, as its `Arrow` kind: any living player wearing a quiver with room, not only the shooter
]]
local Players = game:GetService("Players")

local Jloader = require("@game/ReplicatedStorage/JLoader")

local Ammo = require("@self/Ammo")
local Config = require("@self/Config")
local Landing = require("@self/Landing")
local Owned = require("@self/Owned")
local Pickups = require("@self/Pickups")
local Types = require("@self/Types")
local Wear = require("@self/Wear")

local QuiverService = Jloader.CreateService({ Name = script.Name })

local GlobalFunctions = Jloader.GlobalFunctions

local function living(character: Model): boolean
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	return humanoid ~= nil and humanoid.Health > 0
end

local function wornPool(player: Player): (Types.Pool?, Model?)
	local character = player.Character
	if not character or not Wear.Worn(character) then return nil, nil end

	return Ammo.Of(player), character
end

local function show(character: Model, pool: Types.Pool)
	Ammo.Publish(character, pool)
	Wear.Fill(character, pool.Count, pool.Capacity)
end

local function refresh(player: Player)
	local character = player.Character
	if not character or not living(character) then return end
	if GlobalFunctions.CharacterService.MorphOf(character) then return end

	local name = Owned.Quiver(player, character)
	local capacity = name and Wear.Capacity(name)

	if not name or not capacity or not Wear.Put(character, name) then
		Wear.Remove(character)
		Ammo.Hide(character)
		return
	end

	show(character, Ammo.Equip(player, capacity))
end

local function take(player: Player): boolean
	local pool, character = wornPool(player)
	if not pool or not character or not living(character) then return false end
	if not Ammo.Add(pool) then return false end

	show(character, pool)

	return true
end

function QuiverService:Take(player: Player): boolean
	return take(player)
end

function QuiverService:Loose(player: Player): (boolean, boolean)
	local pool, character = wornPool(player)
	if not pool or not character then return true, false end
	if not Ammo.Loose(pool) then return false, true end

	show(character, pool)

	return true, true
end

function QuiverService:Phase(player: Player, phase: string, nocked: boolean): boolean
	local pool, character = wornPool(player)
	if not pool or not character then return false end

	if phase == "Reloading" then
		pool.Reloading = true
		return true
	end

	if pool.Reloading and nocked and Ammo.Nock(pool) then
		show(character, pool)
	end

	pool.Reloading = false

	return true
end

function QuiverService:Track(shot: Types.Shot)
	local result, at = Landing.Find(shot)
	if not result then return end

	local remaining = shot.FiredAt + at - workspace:GetServerTimeNow()

	task.delay(math.max(remaining, 0) + Config.Settle, function()
		if not shot.Lodged then
			Pickups.Stick(shot, result, at, take)
		end
	end)
end

function QuiverService:Lodge(shot: Types.Shot, victim: Model)
	if shot.Lodged or shot.Taken then return end

	shot.Lodged = true
	Pickups.Remove(shot)

	local root = victim:FindFirstChild("HumanoidRootPart")
	local humanoid = victim:FindFirstChildOfClass("Humanoid")
	if not root or not root:IsA("BasePart") or not humanoid then return end

	local fallen = false

	local function fall()
		if fallen then return end
		fallen = true

		Pickups.Drop(shot, root.Position, take)
	end

	task.delay(Config.LodgeTime, fall)

	if humanoid.Health <= 0 then
		task.delay(Config.DeathDelay, fall)
	else
		humanoid.Died:Once(function()
			task.delay(Config.DeathDelay, fall)
		end)
	end
end

function QuiverService:Init()
	local gear = GlobalFunctions.GearService

	gear.Carried.Follow(refresh, function(player: Player, character: Model)
		local humanoid = character:WaitForChild("Humanoid", gear.Config.BodyTimeout)

		if humanoid and humanoid:IsA("Humanoid") then
			humanoid.Died:Once(function()
				Ammo.Forget(player)
			end)
		end
	end)

	Players.PlayerRemoving:Connect(Ammo.Forget)
end

return QuiverService
