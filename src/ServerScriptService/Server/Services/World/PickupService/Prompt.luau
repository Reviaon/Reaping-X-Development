--[[@
	**Prompt**: the interaction a pickup offers players beside it
	- It is Roblox's own ProximityPrompt, by Jae's choice (2026-11-30), drawn by each client's `PromptHandler`; its text, reach and hold come from `PickupRules`
	- It carries what's on offer as attributes, so each client's `PickupHandler` has all it needs once the prompt streams in
]]
local CollectionService = game:GetService("CollectionService")

local PickupRules = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/PickupRules")
local Prompts = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Interface/Prompts")

local Config = require("./Config")
local Types = require("./Types")

local Prompt = {}

function Prompt.Attach(part: BasePart, centre: Vector3, offer: Types.Offer, triggered: (player: Player) -> ()): Attachment
	local names = PickupRules.Config.Attributes
	local settings = PickupRules.Prompt(offer.Kind)

	local anchor = Instance.new("Attachment")
	anchor.Name = PickupRules.Config.Anchor
	anchor.Position = part.CFrame:PointToObjectSpace(centre)

	local prompt = Prompts.new({
		Action = settings.Action,
		Object = offer.Label or offer.Item,
		Reach = settings.Reach,
		Hold = settings.Hold,
	})

	local details: Types.Details = offer.Details or {}

	for name, value in details do
		prompt:SetAttribute(name, value)
	end

	prompt:SetAttribute(names.Kind, offer.Kind)
	prompt:SetAttribute(names.Item, offer.Item)

	prompt.Triggered:Connect(triggered)
	prompt.Parent = anchor
	CollectionService:AddTag(prompt, PickupRules.Config.Tag)

	anchor.Parent = part

	return anchor
end

function Prompt.InReach(anchor: Attachment, kind: string, character: Model): boolean
	local root = character.PrimaryPart
	return root ~= nil and (root.Position - anchor.WorldPosition).Magnitude <= PickupRules.Prompt(kind).Reach + Config.Slack
end

return Prompt
