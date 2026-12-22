local AmmoService = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Combat/AmmoService")
local CombatConfig = require("@game/ReplicatedStorage/Modules/Client/Controllers/Character/CombatHandler/Config")
local Fire = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Fire")

local Burns = require("./Burns")
local Config = require("./Config")
local Types = require("./Types")

local Arrows = {}

local lit: { [Model]: Types.Lit } = {}

function Arrows.Light(character: Model, anywhere: boolean?): boolean
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	local weapon = character:GetAttribute("EquippedWeapon")
	if not humanoid or humanoid.Health <= 0 or not root or not root:IsA("BasePart") or typeof(weapon) ~= "string" then return false end

	local projectile = CombatConfig:ResolveRanged(weapon)
	if not projectile or projectile.flammable ~= true or not AmmoService.Nocked(character) or Burns.Wet(root) then return false end
	if not anywhere and not Fire.Nearest(root.Position, Fire.Config.Reach + Config.Slack) then return false end

	lit[character] = { Weapon = weapon, Root = root, Ends = os.clock() + Fire.Config.Arrow }
	character:SetAttribute(Fire.Config.Lit, true)

	return true
end

function Arrows.Out(character: Model): boolean
	if not lit[character] then return false end

	lit[character] = nil
	character:SetAttribute(Fire.Config.Lit, nil)

	return true
end

function Arrows.Step(now: number)
	for character, known in lit do
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		local held = character:GetAttribute("EquippedWeapon") == known.Weapon

		if not character:IsDescendantOf(workspace) or not held or not humanoid or humanoid.Health <= 0 or now >= known.Ends or Burns.Wet(known.Root) then
			Arrows.Out(character)
		end
	end
end

return Arrows
