local Players = game:GetService("Players")
local Jloader = require("@game/ReplicatedStorage/JLoader")

local GetUpService = Jloader.CreateService({ Name = script.Name })

GetUpService.Settings = {
	Source = "Ragdoll", --@ RecoveryService source whose get-up clip a player is shielded through, after any ragdoll ends
	Status = "IsRecovering", --@ Hit-immune status held meanwhile (StatusLibrary.HitImmune): hits, shots and throws pass them by and no grab starts; a longer one (a finisher's) is kept
}

local GlobalFunctions = Jloader.GlobalFunctions

local function shield(character: Model)
	local StatusService = GlobalFunctions.StatusService
	if not character.Parent or not StatusService:IsAlive(character) then return end

	local lock = GlobalFunctions.RecoveryService.LockTime(character, GetUpService.Settings.Source)
	if lock <= 0 then return end

	local left = StatusService:GetRemainingTime(character, GetUpService.Settings.Status) or 0
	if left >= lock then return end

	StatusService:ApplyStatus(character, GetUpService.Settings.Status, true, lock)
end

local function watch(character: Model)
	local RagdollService = GlobalFunctions.RagdollService
	local was = RagdollService.IsRagdolled(character)

	character:GetAttributeChangedSignal(RagdollService.Settings.Status):Connect(function()
		local now = RagdollService.IsRagdolled(character)
		if now == was then return end

		was = now

		if not now then
			shield(character)
		end
	end)
end

local function joined(player: Player)
	player.CharacterAdded:Connect(watch)

	if player.Character then
		watch(player.Character)
	end
end

function GetUpService:Init()
	Players.PlayerAdded:Connect(joined)

	for _, player in Players:GetPlayers() do
		joined(player)
	end
end

return GetUpService
