--[[@
	**KillService**: works out who killed whom, and tells the killer
	- **Heard from** `CombatService.Provoked` (swings, shots, throws, tackles, pushes, morphs) and `PairSceneService.Struck` (grabs and finishers)
	- **Credit:** the last player to hit someone gets the death if it comes within `Config.Credit` seconds, whatever finished it
	- **`Credit`** is for harm that isn't a blow (fire): it stands only while nobody else has hit them since
	- **Told:** only the killer (`Slain`), who sees it through `KillHandler`; anything on the server can listen to `Killed(killer, victim, notice)`
]]
local Players = game:GetService("Players")
local Jloader = require("@game/ReplicatedStorage/JLoader")

local KillService = Jloader.CreateService({
	Name = script.Name,
	Signals = {
		Remote = { "Slain" },
	},
})

local Config = require("@self/Config")
local Types = require("@self/Types")

KillService.Killed = Jloader.GlobalFunctions.Signal.new()

local blows: { [Humanoid]: Types.Blow } = setmetatable({}, { __mode = "k" }) :: any
local settled: { [Humanoid]: boolean } = setmetatable({}, { __mode = "k" }) :: any
local started = false

local function kindOf(victim: Model): (Types.Kind, string)
	local player = Players:GetPlayerFromCharacter(victim)
	if player then return "Player", player.DisplayName end

	local mob = victim:GetAttribute(Config.MobAttribute)
	if mob ~= nil then return "Mob", victim.Name end

	return "Dummy", victim.Name
end

local function settle(victim: Model, humanoid: Humanoid)
	if settled[humanoid] then return end
	settled[humanoid] = true

	local blow = blows[humanoid]
	blows[humanoid] = nil
	if not blow or os.clock() - blow.At > Config.Credit or not blow.Killer.Parent then return end

	local kind, name = kindOf(victim)
	local killing = os.clock() - blow.At <= Config.Killing

	local notice: Types.Notice = {
		Name = name,
		Kind = kind,
		Weapon = if killing then blow.Weapon else nil,
		Head = killing and blow.Head,
		Distance = if killing then blow.Distance else nil,
	}

	KillService.Slain:Fire(blow.Killer, notice, Config.Named[kind] == true)
	KillService.Killed:Fire(blow.Killer, victim, notice)
end

local function reach(victim: Model, contact: any): number?
	if typeof(contact) ~= "table" or not contact.Ranged or typeof(contact.Origin) ~= "Vector3" then return nil end

	return (victim:GetPivot().Position - contact.Origin).Magnitude
end

local function struck(attacker: Model?, victim: Model?, contact: any, strike: Types.Strike?)
	if not attacker or not victim or attacker == victim then return end
	if strike and strike.Alive == false then return end

	local killer = Players:GetPlayerFromCharacter(attacker)
	local humanoid = victim:FindFirstChildOfClass("Humanoid")
	if not killer or not humanoid or settled[humanoid] then return end

	local known = blows[humanoid]

	blows[humanoid] = {
		Killer = killer,
		At = os.clock(),
		Weapon = strike and strike.Weapon,
		Head = typeof(contact) == "table" and contact.Head == true,
		Distance = reach(victim, contact),
	}

	if humanoid.Health <= 0 then
		settle(victim, humanoid)
	elseif not known then
		humanoid.Died:Once(function()
			settle(victim, humanoid)
		end)
	end
end

function KillService:Credit(attacker: Model?, victim: Model?)
	local humanoid = victim and victim:FindFirstChildOfClass("Humanoid")
	local known = humanoid and blows[humanoid]

	if known and os.clock() - known.At <= Config.Credit then
		if known.Killer.Character == attacker then
			known.At = os.clock()
		end

		return
	end

	struck(attacker, victim, nil)
end

function KillService:Announce(killer: Player, notice: Types.Notice)
	self.Slain:Fire(killer, notice, true)
end

function KillService:Load()
	if started then return end
	started = true

	Jloader.GetService("CombatService").Provoked:Connect(function(attacker, victim, _damage, contact, strike)
		struck(attacker, victim, contact, strike)
	end)

	Jloader.GlobalFunctions.PairSceneService.Struck:Connect(function(_, attacker, target, hit)
		struck(attacker, target, nil, { Weapon = if typeof(hit) == "table" then hit.Weapon else nil })
	end)
end

return KillService
