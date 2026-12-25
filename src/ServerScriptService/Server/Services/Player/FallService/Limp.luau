--[[@
	**Limp**: a fall nobody lands, from `FallLibrary.Limp` studs
	- **Let go before the ground**, `Config.Limp.Lead` seconds short of it, so the body comes down a ragdoll instead of standing the landing first. Only the server can start that (it has to split a player's joints on its own copy)
	  - What it sees of a player is behind, and its word takes time to reach them, so theirs is called that much sooner
	- **On the ground** it folds up where it hits (`RagdollService.Soak`; a player's own client asks for theirs), and lies longer the harder it fell. Then it gets up as from any ragdoll. The dead stay down
]]
local Players = game:GetService("Players")

local Jloader = require("@game/ReplicatedStorage/JLoader")
local FallLibrary = require("@game/ReplicatedStorage/Libraries/CharacterLibrary/FallLibrary")

local Config = require("./Config")

local Limp = {}

local settings = Config.Limp
local params = RaycastParams.new()
params.RespectCanCollide = true

local function ignored(): { Instance }
	local found = {}

	for _, name in settings.Ignore do
		table.insert(found, workspace.World:FindFirstChild(name))
	end

	return found
end

local function lead(character: Model): number
	local player = Players:GetPlayerFromCharacter(character)

	return settings.Lead + (if player then settings.Behind + math.min(player:GetNetworkPing(), settings.Ping) else 0)
end

local function drop(character: Model, seconds: number)
	local GlobalFunctions = Jloader.GlobalFunctions
	local RagdollService = GlobalFunctions.RagdollService
	local gravity = settings.Gravity

	if RagdollService.IsRagdolled(character) then
		gravity = character:GetAttribute(RagdollService.Settings.GravityAttribute) :: any
	end

	if RagdollService.Ragdoll(character, seconds, gravity) then
		GlobalFunctions.StatusService:ApplyStatus(character, "IsStunned", true, seconds)
	end
end

--@ Where the ground is and the seconds left to it, once a body falling this fast from that height is close enough to be let go.
function Limp.Due(character: Model, root: BasePart, down: number, top: number): (Vector3?, number)
	local ahead = lead(character)
	local gravity = workspace.Gravity
	local deep = down * ahead + gravity * ahead * ahead / 2
	if top - root.Position.Y + deep < FallLibrary.Limp then return nil, 0 end

	local velocity = root.AssemblyLinearVelocity
	local reach = Vector3.new(velocity.X * ahead, -deep - settings.Soles, velocity.Z * ahead)

	params.FilterDescendantsInstances = ignored()

	local hit = workspace:Raycast(root.Position, reach, params)
	if not hit then return nil, 0 end

	local landing = hit.Position.Y + settings.Soles
	if top - landing < FallLibrary.Limp then return nil, 0 end

	return hit.Position, (math.sqrt(down * down + 2 * gravity * math.max(root.Position.Y - landing, 0)) - down) / gravity
end

function Limp.Drop(character: Model, left: number)
	drop(character, left + settings.Slack)
end

function Limp.Lie(character: Model, fallen: number)
	local share = math.clamp((fallen - FallLibrary.Limp) / (FallLibrary.Deadly - FallLibrary.Limp), 0, 1)

	drop(character, settings.Down.Min + (settings.Down.Max - settings.Down.Min) * share)

	if not Players:GetPlayerFromCharacter(character) then
		Jloader.GlobalFunctions.RagdollService.Soak(character)
	end
end

return Limp
