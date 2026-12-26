--[[@
	**PickupRules**: who may take a pickup, read the same way by the server and every client
	- **Rules** are modules in `Libraries/PickupLibrary`, named after their kind. A kind without one can be taken by anyone
	- **Everyone** must be alive and not a morph, whatever the kind
	- **Why not:** a rule can also say why it refused someone (`Refusal`), which their prompt then shows ("Pack full", "5/5"). With no reason the prompt just stays off
	- **What's on offer** is written on its prompt as attributes (`Config.Attributes`, plus the pickup's details), so it streams in with the prompt
	- The server's `PickupService` places pickups and decides; the client's `PickupHandler` only hides prompts
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CharacterService = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Character/CharacterService")

local Config = require("@self/Config")
local Types = require("@self/Types")

local PickupRules = { Config = Config }

local function gather(): { [string]: Types.Rule }
	local rules: { [string]: Types.Rule } = {}
	local library: Instance = ReplicatedStorage

	for _, segment in Config.Library do
		library = library:WaitForChild(segment)
	end

	for _, module in library:GetChildren() do
		if not module:IsA("ModuleScript") then continue end

		local loaded, rule = pcall(require, module)

		if loaded then
			rules[module.Name] = rule
		else
			warn(`[PickupRules] "{module:GetFullName()}" failed to load: {rule}`)
		end
	end

	return rules
end

local rules = gather()

local function text(offer: Instance, name: string): string?
	local value = offer:GetAttribute(name)
	return if typeof(value) == "string" then value else nil
end

function PickupRules.Kind(offer: Instance): string?
	return text(offer, Config.Attributes.Kind)
end

function PickupRules.Item(offer: Instance): string?
	return text(offer, Config.Attributes.Item)
end

function PickupRules.Prompt(kind: string): Types.Prompt
	local rule = rules[kind]
	local own: Types.PromptOverrides = rule and rule.Prompt or {}
	local shared = Config.Prompt

	return {
		Action = own.Action or shared.Action,
		Reach = own.Reach or shared.Reach,
		Hold = own.Hold or shared.Hold,
	}
end

local function able(player: Player): boolean
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")

	return humanoid ~= nil and humanoid.Health > 0 and not CharacterService.MorphOf(character)
end

function PickupRules.Allowed(player: Player, offer: Instance): boolean
	if not able(player) then return false end

	local kind = PickupRules.Kind(offer)
	local rule = kind and rules[kind]

	return not rule or not rule.Allowed or rule.Allowed(player, offer)
end

function PickupRules.Refusal(player: Player, offer: Instance): Types.Refusal?
	if not able(player) then return nil end

	local kind = PickupRules.Kind(offer)
	local rule = kind and rules[kind]

	return if rule and rule.Refusal then rule.Refusal(player, offer) else nil
end

function PickupRules.Watched(): { string }
	local names = { CharacterService.MorphAttribute }

	for _, rule in rules do
		for _, name in rule.Watch or {} do
			if not table.find(names, name) then
				table.insert(names, name)
			end
		end
	end

	return names
end

return PickupRules
