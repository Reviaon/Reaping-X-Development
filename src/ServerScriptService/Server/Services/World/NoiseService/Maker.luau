--[[@
	**Maker**: who counts as making a noise by what they do
	- **Living players only.** One in an animal's body moves like it, and one in the opening scene isn't playing yet; neither is heard
]]
local Players = game:GetService("Players")

local Jloader = require("@game/ReplicatedStorage/JLoader")

local Maker = {}

local SCENE = "InOpening"

function Maker.Root(character: Model?): BasePart?
	if not character or not Players:GetPlayerFromCharacter(character) then return nil end

	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	if not humanoid or humanoid.Health <= 0 or not root or not root:IsA("BasePart") then return nil end

	if character:GetAttribute(SCENE) or Jloader.GlobalFunctions.CharacterService.MorphOf(character) then return nil end

	return root
end

return Maker
