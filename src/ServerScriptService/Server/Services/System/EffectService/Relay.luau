local RunService = game:GetService("RunService")

local CharacterService = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Character/CharacterService")

local Config = require("./Config")
local Fields = require("./Fields")
local Rules = require("./Rules")
local Types = require("./Types")

local Relay = {}

local warned: { [string]: boolean } = {}
local warnings = 0

local function refuse(path: string)
	if not RunService:IsStudio() or warned[path] or warnings >= Config.Warnings then return end

	warned[path] = true
	warnings += 1
	warn(`[EffectService] A client relayed {path}, which Config doesn't list, so nobody else sees it`)
end

local function anchor(rule: Types.Rule, info: any, character: Model, root: BasePart): any
	if rule.Anchor == "Character" then
		return if info.Character == character then character else nil
	end

	local position = info.Position
	if typeof(position) ~= "Vector3" then return nil end

	return if (position - root.Position).Magnitude <= Config.Distance then position else nil
end

local function allowed(rule: Types.Rule, method: any, character: Model): boolean
	if rule.Morph and not CharacterService.MorphOf(character) then return false end
	if rule.AnyMethod then return Fields.Text(method) ~= nil end

	return method == rule.Method
end

function Relay.Clean(player: Player, payload: any): Types.Payload?
	if typeof(payload) ~= "table" or typeof(payload.Info) ~= "table" then return nil end

	local path = Fields.Text(payload.Effect)
	if not path then return nil end

	local rule = Rules.For(path)

	if not rule then
		refuse(path)
		return nil
	end

	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not character or not root or not root:IsA("BasePart") then return nil end
	if not allowed(rule, payload.Method, character) then return nil end

	local at = anchor(rule, payload.Info, character, root)
	if not at then return nil end

	local info: { [string]: any } = { [rule.Anchor] = at }

	for name, field in rule.Fields do
		info[name] = Fields.Read(payload.Info[name], field)
	end

	return {
		Effect = path,
		Method = payload.Method,
		Info = info,
		SkipSender = payload.SkipSender == true,
	}
end

return Relay
