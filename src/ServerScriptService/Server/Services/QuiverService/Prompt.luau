--[[@
	**Prompt**: the interaction a spent arrow offers players beside it
	- **For now** it is Roblox's own ProximityPrompt; only this module and the client's `QuiverHandler` know, so the proper UI replaces it there
	- **Each client** hides it from a player who can't take the arrow; the server still checks whoever triggers it
]]
local AmmoService = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Combat/AmmoService")

local Config = require("./Config")

local Prompt = {}

function Prompt.Offer(arrow: BasePart, triggered: (player: Player) -> ())
	local settings = Config.Prompt

	local anchor = Instance.new("Attachment")
	anchor.Name = AmmoService.Config.Pickup.Anchor

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = settings.Action
	prompt.ObjectText = settings.Object
	prompt.MaxActivationDistance = settings.Reach
	prompt.HoldDuration = settings.Hold
	prompt.RequiresLineOfSight = false
	prompt.Parent = anchor

	prompt.Triggered:Connect(triggered)

	anchor.Parent = arrow
end

function Prompt.InReach(arrow: BasePart, character: Model): boolean
	local root = character.PrimaryPart
	return root ~= nil and (root.Position - arrow.Position).Magnitude <= Config.Prompt.Reach + Config.Prompt.Slack
end

return Prompt
