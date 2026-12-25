--@ Crouching
local Jloader = require("@game/ReplicatedStorage/JLoader")

local CrouchComponent = {}

local REFUSED_BY = { IsCrouching = true, IsBlocking = true, IsSprinting = true, IsSwimming = true, IsClimbing = true }
local START_FADE = 0.3
local STOP_FADE = 0.2
local CAMERA_DROP = -0.65 --@ Studs the camera sinks with the crouch; the slide's -1.3 takes over from it

local stealth = nil

local function report(sneaking: boolean)
	stealth = stealth or Jloader.GetService("StealthService")

	if stealth then
		stealth.ReportSneak:Fire(sneaking)
	end
end

local function dropCamera(drop: number?)
	local camera = Jloader.GetHandler("CameraHandler")

	if camera then
		camera:HoldHeight("Crouch", drop)
	end
end

function CrouchComponent:Init()
end

function CrouchComponent:CanActivate(controller)
	local Character = controller.Character
	if not Character then return false end

	if controller.StatusService:CheckStatuses(Character, REFUSED_BY)
		or controller.StatusService:IsHitYielded(Character)
		or controller.StatusService:IsActionLocked(Character)
	then
		return false
	end

	return true
end

function CrouchComponent:Activate(controller, fade: number?)
	local Character = controller.Character
	if not Character then return end

	if not CrouchComponent:CanActivate(controller) then return end

	controller.StatusService:SetStatus(Character, "IsCrouching", true)
	report(true)
	dropCamera(CAMERA_DROP)

	local track = controller.AnimatorService:PlayTrack(Character, "CrouchIdle", {
		Speed = 1,
		Priority = Enum.AnimationPriority.Idle,
		FadeTime = fade or START_FADE,
	})

	controller.CrouchIdle = track
end

function CrouchComponent:Deactivate(controller, fade: number?)
	local Character = controller.Character
	if not Character then return end

	if controller.StatusService:CheckStatuses(Character, { IsCrouching = true }) then
		controller.StatusService:RemoveStatus(Character, "IsCrouching")
		report(false)
	end

	dropCamera(nil)

	local track = controller.CrouchIdle
	if track then
		track:Stop(fade or STOP_FADE)
		controller.CrouchIdle = nil
	end
end

return CrouchComponent
