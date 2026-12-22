local CollectionService = game:GetService("CollectionService")

local AmmoService = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Combat/AmmoService")
local CombatConfig = require("@game/ReplicatedStorage/Modules/Client/Controllers/Character/CombatHandler/Config")
local Fire = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Fire")

local Air = require("./Air")
local Brush = require("./Brush")
local Burns = require("./Burns")
local Config = require("./Config")
local Types = require("./Types")

local Held = {}

local lit: { [Model]: Types.Lit } = {}
local struck: { [Model]: number } = setmetatable({}, { __mode = "k" }) :: any

local function fuelOf(character: Model, weapon: string): Types.Fuel?
	local flame = CombatConfig:ResolveFlame(weapon)

	if flame then
		local wick = character:FindFirstChild(flame.wick, true)
		return if wick and wick:IsA("Attachment") then { Seconds = flame.seconds, Wick = wick } else nil
	end

	local projectile = CombatConfig:ResolveRanged(weapon)

	return if projectile and projectile.flammable == true and AmmoService.Nocked(character) then { Seconds = Fire.Config.Arrow } else nil
end

local function kindle(wick: Attachment, seconds: number)
	local clock = workspace:GetServerTimeNow()

	wick:SetAttribute(Fire.Config.Kind, "Torch")
	wick:SetAttribute(Fire.Config.TouchAttribute, Config.Held.Touch)
	wick:SetAttribute(Fire.Config.RadiusAttribute, Config.Held.Radius)
	wick:SetAttribute(Fire.Config.Began, clock)
	wick:SetAttribute(Fire.Config.Ends, clock + seconds)
	CollectionService:AddTag(wick, Fire.Config.Tag)
end

local function middle(known: Types.Lit): Vector3
	return if known.Wick then known.Wick.WorldPosition else known.Root.Position + Vector3.yAxis * Config.Water
end

function Held.Is(character: Model): boolean
	return lit[character] ~= nil
end

function Held.Light(character: Model, anywhere: boolean?): boolean
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	local weapon = character:GetAttribute("EquippedWeapon")
	if not humanoid or humanoid.Health <= 0 or not root or not root:IsA("BasePart") or typeof(weapon) ~= "string" then return false end

	local fuel = fuelOf(character, weapon)
	if not fuel then return false end
	if not anywhere and not Fire.Nearest(root.Position, Fire.Config.Reach + Config.Slack, character) then return false end

	local known: Types.Lit = { Weapon = weapon, Root = root, Ends = os.clock() + fuel.Seconds, Wick = fuel.Wick, Soaked = 0 }
	if Fire.Wet(middle(known)) then return false end

	lit[character] = known
	character:SetAttribute(Fire.Config.Lit, true)

	if fuel.Wick then
		kindle(fuel.Wick, fuel.Seconds)
	end

	return true
end

function Held.Out(character: Model): boolean
	local known = lit[character]
	if not known then return false end

	lit[character] = nil
	character:SetAttribute(Fire.Config.Lit, nil)

	if known.Wick then
		CollectionService:RemoveTag(known.Wick, Fire.Config.Tag)
	end

	return true
end

function Held.Step(now: number)
	for character, known in lit do
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		local held = character:GetAttribute("EquippedWeapon") == known.Weapon

		if not character:IsDescendantOf(workspace) or not held or not humanoid or humanoid.Health <= 0 or now >= known.Ends or Fire.Wet(middle(known)) then
			Held.Out(character)
		end
	end
end

function Held.Weather(delta: number)
	for character, known in lit do
		local air = Air.At(middle(known))
		known.Soaked += air.Rain * Config.Held.Soak * delta

		if known.Soaked >= 1 or Air.Blows(air) then
			Held.Out(character)
		end
	end
end

function Held.Struck(attacker: Model, victim: Model, contact: any, strike: any)
	local known = lit[attacker]
	if not known or not known.Wick or typeof(strike) ~= "table" or strike.Weapon ~= known.Weapon then return end

	local now = os.clock()
	if now - (struck[victim] or -math.huge) < Config.Held.Again then return end

	local at = if typeof(contact) == "table" and typeof(contact.Point) == "Vector3" then contact.Point else known.Wick.WorldPosition

	if Burns.Start(victim, at, nil, attacker) then
		struck[victim] = now
	end
end

function Held.Swung(character: Model)
	local known = lit[character]
	if not known or not known.Wick then return end

	task.delay(Config.Held.Swing, function()
		if lit[character] == known and known.Wick then
			Brush.At(known.Wick.WorldPosition, character)
		end
	end)
end

return Held
