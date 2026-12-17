local Jloader = require("@game/ReplicatedStorage/JLoader")
local PlacementRules = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/PlacementRules")

local Config = require("./Config")
local Types = require("./Types")

local Check = {}

local function finite(pivot: CFrame): boolean
	for _, component in { pivot:GetComponents() } do
		if component ~= component or math.abs(component) == math.huge then return false end
	end

	return true
end

function Check.Request(player: Player, pivot: unknown): Types.Request?
	if typeof(pivot) ~= "CFrame" or not finite(pivot) then return nil end

	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not character or not humanoid or humanoid.Health <= 0 or not root or not root:IsA("BasePart") then return nil end

	local status = Jloader.GlobalFunctions.StatusService
	if status:IsHitYielded(character) or status:IsActionLocked(character) then return nil end

	local tool, name = PlacementRules.Held(character)
	if not tool or not name then return nil end

	local upright = pivot:Orthonormalize()
	if PlacementRules.Problem(name, upright, root.Position, Config.Slack) then return nil end

	return { Tool = tool, Name = name, Pivot = upright }
end

return Check
