--[[@
	**RunCameraHandler**: the view runs with the body
	- **A small give under each foot:** straight down and back, read off the sprint clip's own place, so camera and body are never out of step
	- **Nothing else moves:** the view never rolls, nods, sways, or slides closer and away with the run. Those are what made it sickening, so the horizon stays still
	- **Quiet when it should be:** gone in the air, against a wall, and whenever the sprint clip isn't playing. Off for players who ask Roblox for less motion
	- **Drawn by** `CameraHandler:HoldOffset`; nothing here writes the camera
]]
local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")

local Jloader = require("@game/ReplicatedStorage/JLoader")
local RunCameraHandler = Jloader.CreateHandler({ Name = script.Name })

local Config = require("@self/Config")

type Runner = {
	Controller: any,
	Root: BasePart,
	Humanoid: Humanoid,
	Share: number,
	Phase: number,
	Quiet: boolean,
}

local FLAT = Vector3.new(1, 0, 1)
local PER_STRIDE = 2 * 2 * math.pi --@ Two feet land in each

local runner: Runner? = nil

local function pace(speed: number): number
	local share = math.clamp((speed - Config.LeastSpeed) / (Config.FullSpeed - Config.LeastSpeed), 0, 1)

	return share * share * (3 - 2 * share)
end

local function rest(now: Runner)
	now.Share = 0

	if now.Quiet then return end

	now.Quiet = true
	Jloader.GetHandler("CameraHandler"):HoldOffset(Config.Hold, nil)
end

local function step(now: Runner, dt: number)
	local camera = workspace.CurrentCamera
	if not camera or not now.Root.Parent then return end

	if GuiService.ReducedMotionEnabled or camera.CameraType == Enum.CameraType.Scriptable then
		rest(now)
		return
	end

	local track: AnimationTrack? = now.Controller[Config.Track]
	local running = track ~= nil and track.IsPlaying and track.Length > 0
		and now.Humanoid.FloorMaterial ~= Enum.Material.Air
	local goal = if running then pace((now.Root.AssemblyLinearVelocity * FLAT).Magnitude) else 0

	now.Share += (goal - now.Share) * (1 - math.exp(-(if goal > now.Share then Config.EaseIn else Config.EaseOut) * dt))

	if not running and now.Share < 0.01 then
		rest(now)
		return
	end

	if track and running then
		now.Phase = track.TimePosition / track.Length % 1
	end

	now.Quiet = false
	Jloader.GetHandler("CameraHandler"):HoldOffset(
		Config.Hold,
		-Vector3.yAxis * Config.Drop * now.Share * math.cos((now.Phase - Config.Late) * PER_STRIDE)
	)
end

function RunCameraHandler:InitCharacter(controller)
	local character = controller.Character
	local root = character and character:WaitForChild("HumanoidRootPart", 10)
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not root or not humanoid or controller.Character ~= character then return end

	runner = {
		Controller = controller,
		Root = root,
		Humanoid = humanoid,
		Share = 0,
		Phase = 0,
		Quiet = true,
	}
end

function RunCameraHandler:Load()
	RunService:BindToRenderStep(script.Name, Enum.RenderPriority.Camera.Value + 1, function(dt)
		if runner then
			step(runner, math.max(dt, 1e-4))
		end
	end)
end

return RunCameraHandler
