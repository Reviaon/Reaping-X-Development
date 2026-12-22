--[[@
	**ArcherService**: NPCs that shoot a bow at the nearest player, for hearing and testing arrows
	- **`Post`** puts an NPC under `World.Live` to work in one of `Config.Modes`: `Miss` sends real arrows past the player's head and never hurts them, `Hit` shoots at them, `Fire` shoots burning arrows at them
	- **`Dismiss`** sends one home, or all of them
	- Their shots go out through `RangedService:Loose`, so a client can't tell them from a player's: the trail, whiz, impact and glass are the same
]]
local RunService = game:GetService("RunService")

local Jloader = require("@game/ReplicatedStorage/JLoader")
local GlobalFunctions = Jloader.GlobalFunctions

local Fire = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Fire")

local Aim = require("@self/Aim")
local Config = require("@self/Config")
local Cycle = require("@self/Cycle")
local Types = require("@self/Types")

type Archer = Types.Archer

local ArcherService = Jloader.CreateService({ Name = script.Name })

ArcherService.Config = Config

local archers: { [Model]: Archer } = {}
local started = false

local function arm(archer: Archer): boolean
	if archer.Armed then return archer.Model:GetAttribute("EquippedWeapon") == archer.Weapon end
	if not GlobalFunctions.ServerController:GetProfile(archer.Model) then return false end

	local tool, problem = GlobalFunctions.ServerController.CharacterProfile.BuildWeaponTool(archer.Weapon)
	archer.Armed = true

	if not tool then
		warn(`[ArcherService] {problem}`)
		return false
	end

	tool.Parent = archer.Model
	archer.Humanoid.AutoRotate = false

	local idle = archer.Weapon .. "Idle"

	if GlobalFunctions.AnimatorService:HasAnimation(idle) then
		GlobalFunctions.AnimatorService:PlayTrack(archer.Model, idle, { Priority = Enum.AnimationPriority.Action, Loop = true })
	end

	return true
end

local function stunned(model: Model): boolean
	return GlobalFunctions.StatusService:CheckStatuses(model, { IsStunned = true, IsRagdolled = true, InPairScene = true })
end

local function step()
	local now = os.clock()

	for model, archer in archers do
		if not model:IsDescendantOf(workspace) or archer.Humanoid.Health <= 0 then
			ArcherService:Dismiss(model)
		elseif arm(archer) then
			if stunned(model) then
				Cycle.Rest(archer)
			else
				Cycle.Step(archer, now)
			end
		end
	end
end

function ArcherService:Post(model: Model, mode: string?): boolean
	local name = mode or Config.Default
	local settings = Config.Modes[name]
	local root = model:FindFirstChild("HumanoidRootPart")
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if not settings or not root or not root:IsA("BasePart") or not humanoid then return false end

	model:SetAttribute(Config.Attribute, name)
	model:SetAttribute(Fire.Config.Lit, if settings.Lit then true else nil)

	archers[model] = {
		Model = model,
		Root = root,
		Humanoid = humanoid,
		Mode = settings,
		Weapon = Config.Weapon,
		Phase = "Idle",
		Ends = 0,
		Pass = 1,
		Pitch = 0,
		Armed = false,
		Tracks = {},
	}

	return true
end

function ArcherService:Dismiss(model: Model?)
	if model then
		local archer = archers[model]
		if not archer then return end

		archers[model] = nil

		if model.Parent then
			Cycle.Rest(archer)
			Aim.Relax(archer)
		end

		return
	end

	for posted in table.clone(archers) do
		self:Dismiss(posted)
		posted:Destroy()
	end
end

function ArcherService:Load()
	if started then return end
	started = true

	RunService.Heartbeat:Connect(step)
end

return ArcherService
