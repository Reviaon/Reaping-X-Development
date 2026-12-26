--[[@
	**Prompts**: the one place interactions with the world are made, so they all look and read the same
	- **`Prompts.new(offer)`** returns a ProximityPrompt with no look of its own; each client's `PromptHandler` draws it. Parent it to an Attachment or a part
	- **Text** reads as one phrase, `Action Object` ("Pick up Rock"); a prompt that is held reads "Hold to pick up Rock"
	- **`Prompts.Refuse(prompt, refusal?)`** says why this player can't use a prompt that is off ("Pack full", "5/5"); nil takes it back
]]
local CollectionService = game:GetService("CollectionService")

local Config = require("@self/Config")
local Types = require("@self/Types")

local Prompts = { Config = Config }

export type Offer = Types.Offer
export type Refusal = Types.Refusal

function Prompts.new(offer: Types.Offer): ProximityPrompt
	local prompt = Instance.new("ProximityPrompt")
	prompt.Style = Enum.ProximityPromptStyle.Custom
	prompt.ActionText = offer.Action
	prompt.ObjectText = offer.Object or ""
	prompt.MaxActivationDistance = offer.Reach
	prompt.HoldDuration = offer.Hold or 0
	prompt.RequiresLineOfSight = false
	;(prompt :: any).MaxIndicatorDistance = offer.Reach + Config.Beyond

	return prompt
end

function Prompts.Refuse(prompt: ProximityPrompt, refusal: Types.Refusal?)
	prompt:SetAttribute(Config.Attributes.Text, refusal and refusal.Text)
	prompt:SetAttribute(Config.Attributes.Count, refusal and refusal.Count)

	if refusal then
		CollectionService:AddTag(prompt, Config.Refused)
	else
		CollectionService:RemoveTag(prompt, Config.Refused)
	end
end

function Prompts.Refusal(prompt: ProximityPrompt): Types.Refusal?
	local text = prompt:GetAttribute(Config.Attributes.Text)
	local count = prompt:GetAttribute(Config.Attributes.Count)

	return if typeof(text) == "string" then { Text = text, Count = if typeof(count) == "string" then count else nil } else nil
end

function Prompts.Place(prompt: ProximityPrompt): Vector3?
	local parent = prompt.Parent

	if not parent or not parent:IsDescendantOf(workspace) then return nil end
	if parent:IsA("Attachment") then return parent.WorldPosition end

	return if parent:IsA("PVInstance") then parent:GetPivot().Position else nil
end

return Prompts
