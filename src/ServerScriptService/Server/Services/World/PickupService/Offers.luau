local Debris = game:GetService("Debris")

local Jloader = require("@game/ReplicatedStorage/JLoader")
local PickupRules = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/PickupRules")

local Config = require("./Config")
local Prompt = require("./Prompt")
local Rest = require("./Rest")
local Types = require("./Types")

local GlobalFunctions = Jloader.GlobalFunctions

local Offers = { Taken = GlobalFunctions.Signal.new() }

local function folder(): Instance
	local found: Instance = workspace

	for _, segment in Config.Folder do
		found = found:FindFirstChild(segment) or found
	end

	return found
end

local function coreOf(instance: PVInstance): BasePart?
	if instance:IsA("BasePart") then return instance end
	if instance:IsA("Model") and instance.PrimaryPart then return instance.PrimaryPart end

	return instance:FindFirstChildWhichIsA("BasePart", true)
end

function Offers.Put(instance: PVInstance, offer: Types.Offer): boolean
	local core = coreOf(instance)

	if not core then
		warn(`[PickupService] {offer.Kind} "{offer.Item}" has no part to put a prompt on`)
		instance:Destroy()
		return false
	end

	local busy = false
	local anchor: Attachment

	local function triggered(player: Player)
		local character = player.Character

		if busy or not character or not instance:IsDescendantOf(workspace) then return end
		if not Prompt.InReach(anchor, offer.Kind, character) then return end
		if GlobalFunctions.StatusService:IsHitYielded(character) then return end

		local prompt = anchor:FindFirstChildOfClass("ProximityPrompt")
		if not prompt or not PickupRules.Allowed(player, prompt) then return end

		busy = true

		local point = anchor.WorldPosition
		local ran, given = pcall(offer.Give, player, character)

		if not ran then
			warn(`[PickupService] Giving {offer.Kind} "{offer.Item}" to {player.Name} failed: {given}`)
		end

		if not ran or not given then
			busy = false
			return
		end

		instance:Destroy()
		Offers.Taken:Fire(player, offer, point)
	end

	local bounds = Rest.Bounds(instance)

	anchor = Prompt.Attach(core, bounds.Position, offer, triggered)
	instance.Parent = folder()

	if offer.Lifetime then
		Debris:AddItem(instance, offer.Lifetime)
	end

	return true
end

return Offers
