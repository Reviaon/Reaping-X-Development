local IdleComponent = {}

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Animations = ReplicatedStorage:WaitForChild("Storage"):WaitForChild("Animations")
local SlideConfig = require("@game/ReplicatedStorage/Modules/Client/Controllers/Character/MovementHandler/@Components/SlideComponent/Config")

local IDLE_PRIORITY = Enum.AnimationPriority.Action
local IDLE_SUFFIX = "Idle"
local FADE_TIME = 0.3

local BLOCKING_STATUSES = { "IsCrouching", "IsDiving", "IsBlocking", "IsSwimming", "IsClimbing" }

local AIRBORNE_STATES = {
	[Enum.HumanoidStateType.Jumping] = true,
	[Enum.HumanoidStateType.Freefall] = true,
	[Enum.HumanoidStateType.Landed] = true,
	[Enum.HumanoidStateType.Seated] = true,
	[Enum.HumanoidStateType.Dead] = true,
}

local SCOPE = "Idle"

local _animationExists = {}

local function animationExists(name: string): boolean
	local cached = _animationExists[name]
	if cached ~= nil then return cached end

	local found = Animations:FindFirstChild(name, true) ~= nil
	_animationExists[name] = found

	return found
end

local function stopIdle(controller)
	local state = controller:Scope(SCOPE)

	if not state.track then return end

	state.track:Stop(FADE_TIME)
	state.track = nil
	state.currentAnim = nil
end

local function idlePriority(weapon): Enum.AnimationPriority
	local name = weapon and weapon.idle_priority
	if typeof(name) ~= "string" then return IDLE_PRIORITY end

	local ok, priority = pcall(function() return Enum.AnimationPriority[name] end)
	return ok and priority or IDLE_PRIORITY
end

local function pausedByAim(controller, equipped: string): boolean
	local ranged = controller.CombatConfig:ResolveRanged(equipped)

	return ranged ~= nil
		and ranged.pause_idle == true
		and controller.StatusService:CheckStatuses(controller.Character, { IsAiming = true })
end

local function slidingHeld(controller, equipped: string): boolean
	return controller.StatusService:CheckStatuses(controller.Character, { [SlideConfig.Status] = true })
		and animationExists(equipped .. SlideConfig.Held.Suffix)
end

local function shouldIdle(controller, equipped: string, weapon): boolean
	local Character = controller.Character
	local Humanoid = controller.Humanoid

	if not Character or not Humanoid then return false end
	if Humanoid.Health <= 0 then return false end

	if Humanoid.MoveDirection.Magnitude > 0 and not (weapon and weapon.idle_while_moving) then return false end

	if Humanoid.FloorMaterial == Enum.Material.Air then return false end
	if AIRBORNE_STATES[Humanoid:GetState()] then return false end

	for _, status in BLOCKING_STATUSES do
		if controller.StatusService:CheckStatuses(Character, { [status] = true }) then
			return false
		end
	end

	if pausedByAim(controller, equipped) then return false end
	if slidingHeld(controller, equipped) then return false end

	return not controller.PairSceneService.IsInScene(Character)
end

local function update(controller)
	local state = controller:Scope(SCOPE)
	local config = controller.CombatConfig
	local equipped = config and config:ResolveEquippedWeapon(controller)
	local weapon = equipped and config.WeaponConfig[equipped]

	if not equipped or not shouldIdle(controller, equipped, weapon) then
		stopIdle(controller)
		return
	end

	local desired = equipped .. IDLE_SUFFIX

	if state.currentAnim and state.currentAnim ~= desired then
		stopIdle(controller)
	end

	if state.track and state.track.IsPlaying then return end
	if not animationExists(desired) then return end

	state.track = controller.AnimatorService:PlayTrack(controller.Character, desired, {
		Speed = 1,
		Priority = idlePriority(weapon),
		FadeTime = FADE_TIME,
		Loop = true,
	})

	state.currentAnim = desired
end

function IdleComponent:Init(controller)
	IdleComponent.Reset(controller)

	if not controller.Character then return end

	local state = controller:Scope(SCOPE)
	state.trove = controller.Trove.new()

	state.trove:Add(RunService.RenderStepped:Connect(function()
		update(controller)
	end))

	state.trove:Add(controller.Humanoid.Died:Connect(function()
		IdleComponent.Reset(controller)
	end))

	update(controller)
end

function IdleComponent.Reset(controller)
	if not controller then return end

	stopIdle(controller)

	local state = controller:Scope(SCOPE)

	if state.trove then
		state.trove:Clean()
		state.trove = nil
	end
end

return IdleComponent
