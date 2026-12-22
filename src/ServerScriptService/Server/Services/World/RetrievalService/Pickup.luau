local Players = game:GetService("Players")

local Jloader = require("@game/ReplicatedStorage/JLoader")
local CorpseLibrary = require("@game/ReplicatedStorage/Libraries/CharacterLibrary/CorpseLibrary")

local Config = require("./Config")

local Pickup = {}

function Pickup.Body(character: Model): Model?
	return Jloader.GetService("CorpseService"):Resolve(character)
end

function Pickup.Point(corpse: Model): Vector3?
	local torso = corpse:FindFirstChild("Torso") or corpse:FindFirstChild("HumanoidRootPart")
	return if torso and torso:IsA("BasePart") then torso.Position else nil
end

function Pickup.Along(corpse: Model): Vector3
	local torso = corpse:FindFirstChild("Torso") or corpse:FindFirstChild("HumanoidRootPart")
	if not torso or not torso:IsA("BasePart") then return Vector3.zAxis end

	local level = Vector3.new(1, 0, 1)
	local spine, shoulders = torso.CFrame.UpVector * level, torso.CFrame.RightVector * level

	if spine.Magnitude >= Config.Flat then return spine.Unit end

	return if shoulders.Magnitude > 1e-3 then shoulders.Unit else Vector3.zAxis
end

function Pickup.Claim(corpse: Model, id: number)
	corpse:SetAttribute(CorpseLibrary.RetrievingAttribute, id)
end

function Pickup.Leave(corpse: Model)
	corpse:SetAttribute(CorpseLibrary.IrretrievableAttribute, true)
end

function Pickup.Take(character: Model, id: number)
	local corpse = Pickup.Body(character)
	if not corpse or corpse:GetAttribute(CorpseLibrary.RetrievingAttribute) ~= id then return end

	corpse:SetAttribute(CorpseLibrary.GrabbedAttribute, id)

	task.delay(Config.Grace, function()
		if not corpse.Parent then return end

		local player = Players:GetPlayerFromCharacter(corpse)

		if player and player.Parent and player.Character == corpse then
			player:LoadCharacter()
		else
			corpse:Destroy()
		end
	end)
end

return Pickup
