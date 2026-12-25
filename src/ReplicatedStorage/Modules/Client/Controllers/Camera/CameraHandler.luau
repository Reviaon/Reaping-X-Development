local Jloader = require("@game/ReplicatedStorage/JLoader")
local CameraHandler = Jloader.CreateHandler({Name = script.Name})
CameraHandler.Morphs = true

--@ Services
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local Players = game:GetService("Players")

--@ Modules
local GlobalFunctions = Jloader.GlobalFunctions
local Spring = GlobalFunctions.Spring
local InputHandler = GlobalFunctions.InputHandler
local MouseModule = GlobalFunctions.MouseModule
local ClientController = GlobalFunctions.ClientController
local ShakeLibrary = require("@game/ReplicatedStorage/Libraries/CameraLibrary/ShakeLibrary")
local DynamicLibrary = require("@game/ReplicatedStorage/Libraries/CameraLibrary/DynamicLibrary")

type PullBack = {
	Time: number, --@ Seconds from the eyes to the player's own zoom
	Tilt: number?, --@ Degrees the view leans down over the shot, which lifts the camera as it goes back
	Fov: number?, --@ Degrees the view widens by in the middle of the shot
	Lift: number?, --@ Studs the camera rises over the head before it goes back, so it never passes through the head or worn gear; gone again by the end
}

--@ Constants
local Camera = Workspace.CurrentCamera

local SHIFT_LOCK_OFFSET = Vector3.new(2, 0, 0)
local SHIFT_LOCK_ON_SPAWN = true --@ Every spawn starts in this state; LeftControl still toggles it
local MOUSE_OBJECT = nil

local FIRST_PERSON_ZOOM = 0.6 --@ Camera distance at or under which the player had chosen first person themselves
local OPEN_ZOOM = 12.5 --@ Distance gone back to when a wall had the camera squeezed in as the hold began (Roblox's own default zoom)
local SQUEEZE_REACH = 1 --@ Studs behind the camera a wall may be and still count as squeezing it
local FIRST_PERSON_RETURN: PullBack = { Time = 1 } --@ How the camera pulls back out of a held first person when the scene letting go names no shot of its own
local PULL_START = 2.2 --@ How gently a pull-back sets off; 1 starts at full pace
local PULL_LIFTED = 0.2 --@ Share of a pull-back by which its `Lift` is fully up
local PULL_SETTLE = 2.6 --@ How long it takes to come to rest; higher spends more of the shot gliding to a stop

local TRANSITION_IN_SPEED = 60
local TRANSITION_OUT_SPEED = 30

local ROTATION_SPEED = 20
local USE_SMOOTH_ROTATION = false
local RETURN_RATE = 16 --@ How quickly the body comes round to the camera after a sprint let it face its own way; a swing, an aim or a block still faces at once
local RETURN_SNAP = { IsAttacking = true, IsAiming = true, IsBlocking = true, IsDiving = true }
local USE_DYNAMIC_INFLUENCE = false

--@ Dynamic camera offset (drift) — tune to taste.
local ORIGIN_FOLLOW_SPEED = 20 --@ how fast the origin part catches up to the torso (lower = more drift)
local DRIFT_STRENGTH = 0.4 --@ fraction of the origin's lag applied as camera drift
local DRIFT_MAX = 2 --@ max drift magnitude, in studs

local INFLUENCE_FLOOR = 0.2
local INFLUENCE_BLEND = 6
local _influenceLevel = INFLUENCE_FLOOR

local SUBJECT_HEIGHT_OFFSET = 1.5 --@ Torso subject sits at chest level; raise to the Humanoid subject's default head-level POV

--@ Springs
CameraHandler.cameraOffsetSpring = Spring.new(Vector3.zero)
CameraHandler.cameraOffsetSpring.Damper = 1

local shakeSpring = Spring.new(Vector3.zero)
shakeSpring.Damper = 0.8
shakeSpring.Speed = 40

local function punchSpring()
	local spring = Spring.new(0)
	spring.Speed = DynamicLibrary.Punch.Speed
	spring.Damper = DynamicLibrary.Punch.Damper
	return spring
end

local punchFov = punchSpring()
local punchRoll = punchSpring()

local sceneFov = Spring.new(0)
sceneFov.Speed = DynamicLibrary.FovSpeed
sceneFov.Damper = 1

local kickFov = Spring.new(0)
kickFov.Speed = DynamicLibrary.Kick.RiseSpeed
kickFov.Damper = 1

local heldFov = Spring.new(0)
heldFov.Speed = DynamicLibrary.HoldFovSpeed
heldFov.Damper = 1

local sink = Spring.new(0)
sink.Speed = DynamicLibrary.Sink.Speed
sink.Damper = 1

local dip = Spring.new(0)
dip.Speed = DynamicLibrary.Sink.DipSpeed
dip.Damper = 1

local fovHolds = {}
local heightHolds: { [any]: number? } = {}
local lockHolds: { [any]: boolean? } = {}
local offsetHolds: { [any]: Vector3? } = {}
local viewHolds: { [any]: boolean? } = {}
local viewBefore: { Mode: Enum.CameraMode, Distance: number }? = nil
local viewReturn: {
	Shot: PullBack,
	Elapsed: number,
	Share: number,
	Fov: number,
	Lift: number,
	Least: number,
	Most: number,
	Distance: number,
}? = nil

local kickToken = 0

local swayOffset = Spring.new(Vector3.zero)
swayOffset.Speed = DynamicLibrary.Sway.Speed
swayOffset.Damper = DynamicLibrary.Sway.Damper

local swayRoll = Spring.new(0)
swayRoll.Speed = DynamicLibrary.Sway.Speed
swayRoll.Damper = DynamicLibrary.Sway.Damper

local sceneProfiles = {}
local activeProfile = nil
local activePartner = nil
local markerConnections = {}
local lastMarkerAt = 0

--@ Components
CameraHandler.components = {};

CameraHandler.components = Jloader.GlobalFunctions.Components.Load(script)

--@ State
local shiftLockEnabled = false
local inputConnections = {};

local inputActions = {
	Morphs = true,
	Began = {
		[Enum.KeyCode.LeftControl] = {
			canHold = false,
			action = function(controller)
				CameraHandler:ToggleShiftLock(not shiftLockEnabled, controller)
			end,
		} 
	},
	Ended = {

	}
}

function CameraHandler:Init()
	InputHandler.Init();
	InputHandler.BindInput(inputActions, inputConnections, ClientController);
end

local function lockOffset(): Vector3
	if next(viewHolds) ~= nil or not (shiftLockEnabled or next(lockHolds) ~= nil) then return Vector3.zero end

	return SHIFT_LOCK_OFFSET * (if viewReturn then viewReturn.Share else 1)
end

local function applyLock()
	local locked = shiftLockEnabled or next(lockHolds) ~= nil

	UserInputService.MouseBehavior = locked and Enum.MouseBehavior.LockCenter or Enum.MouseBehavior.Default
	CameraHandler.cameraOffsetSpring.Speed = locked and TRANSITION_IN_SPEED or TRANSITION_OUT_SPEED
	CameraHandler.cameraOffsetSpring.Target = lockOffset()
end

local function endReturn()
	local back = viewReturn
	if not back then return end

	local player = Players.LocalPlayer

	viewReturn = nil
	player.CameraMaxZoomDistance = back.Most
	player.CameraMinZoomDistance = back.Least
	CameraHandler.cameraOffsetSpring.Target = lockOffset()
end

local function smooth(value: number): number
	local share = math.clamp(value, 0, 1)

	return share * share * (3 - 2 * share)
end

local function stepReturn(deltaTime: number)
	local back = viewReturn
	if not back then return end

	if back.Elapsed >= back.Shot.Time then
		endReturn()
		return
	end

	back.Elapsed = math.min(back.Elapsed + deltaTime, back.Shot.Time)

	local player = Players.LocalPlayer
	local progress = back.Elapsed / back.Shot.Time
	local share = 1 - (1 - progress ^ PULL_START) ^ PULL_SETTLE
	local distance = back.Least + (back.Distance - back.Least) * share
	local lean = math.rad(back.Shot.Tilt or 0) * (share - back.Share)

	back.Share = share
	back.Fov = (back.Shot.Fov or 0) * math.sin(math.pi * progress) ^ 2
	back.Lift = (back.Shot.Lift or 0) * smooth(progress / PULL_LIFTED) * (1 - smooth((progress - PULL_LIFTED) / (1 - PULL_LIFTED)))

	player.CameraMaxZoomDistance = distance
	player.CameraMinZoomDistance = distance
	CameraHandler.cameraOffsetSpring.Target = lockOffset()

	if lean ~= 0 then
		Camera.CFrame *= CFrame.Angles(-lean, 0, 0)
	end
end

local function zoomWanted(player: Player): number
	local focus, at = Camera.Focus.Position, Camera.CFrame.Position
	local offset = at - focus
	local distance = offset.Magnitude
	if distance <= FIRST_PERSON_ZOOM then return distance end

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { player.Character :: any }

	local squeezed = workspace:Raycast(focus, offset.Unit * (distance + SQUEEZE_REACH), params) ~= nil

	return if squeezed then math.max(distance, OPEN_ZOOM) else distance
end

local function applyView(shot: PullBack?)
	local player = Players.LocalPlayer
	local held, before = next(viewHolds) ~= nil, viewBefore

	if held and not before then
		local returning = viewReturn
		endReturn()

		viewBefore = {
			Mode = player.CameraMode,
			Distance = if returning then returning.Distance else zoomWanted(player),
		}
		player.CameraMode = Enum.CameraMode.LockFirstPerson
	elseif before and not held then
		local least = player.CameraMinZoomDistance

		viewBefore = nil
		player.CameraMode = before.Mode
		viewReturn = {
			Shot = shot or FIRST_PERSON_RETURN,
			Elapsed = 0,
			Share = 0,
			Fov = 0,
			Lift = 0,
			Least = least,
			Most = player.CameraMaxZoomDistance,
			Distance = math.clamp(before.Distance, least, player.CameraMaxZoomDistance),
		}
	end

	applyLock()
end

local originCache = nil

local function getOriginCache()
	if originCache then
		return originCache
	end

	local template = Instance.new("Part")
	template.Name = "CameraOrigin"
	template.Anchored = true
	template.CanCollide = false
	template.CanQuery = false
	template.CanTouch = false
	template.Transparency = 1
	template.Size = Vector3.new(1, 1, 1)

	originCache = GlobalFunctions.PartCache.new(template, 2)
	template:Destroy()

	return originCache
end

local function heldOffset(): Vector3
	local total = Vector3.zero

	for _, held in offsetHolds do
		total += held
	end

	return total
end

local function getTorso(Character)
	return Character
		and (
			Character:FindFirstChild("Torso")
			or Character:FindFirstChild("UpperTorso")
			or Character:FindFirstChild("HumanoidRootPart")
		)
end

local function unwatchMarkers()
	for _, connection in markerConnections do
		connection:Disconnect()
	end

	table.clear(markerConnections)
end

local function watchMarkers(characters: { Model }, scene)
	unwatchMarkers()

	if not scene.Marker then return end

	local function onMarker()
		local now = os.clock()
		if now - lastMarkerAt < scene.MarkerSpacing then return end

		lastMarkerAt = now
		CameraHandler:Shake(scene.MarkerShake)
	end

	local function watchTrack(track: AnimationTrack)
		table.insert(markerConnections, track:GetMarkerReachedSignal(scene.Marker):Connect(onMarker))
	end

	for _, character in characters do
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
		if not animator then continue end

		for _, track in animator:GetPlayingAnimationTracks() do
			watchTrack(track)
		end

		table.insert(markerConnections, animator.AnimationPlayed:Connect(watchTrack))
	end
end

function CameraHandler:CreateCameraObject(controller)

	if controller._camera_origin then
		getOriginCache():ReturnPart(controller._camera_origin)
		controller._camera_origin = nil
	end

	local _camera_origin = getOriginCache():GetPart()
	controller._camera_origin = _camera_origin

	local torso = getTorso(controller.Character)

	if torso then
		_camera_origin.CFrame = torso.CFrame
	end

	return _camera_origin
end

function CameraHandler:InitCharacter(controller)
	local Character = controller.Character	

	if not Character then return warn("@CHARACTER FAILED TO LOAD") end

	--@ Tear down any loop/pooled part left over from a previous character.
	CameraHandler:Cleanup(controller)

	local _humanoid = Character:WaitForChild("Humanoid")
	Character:WaitForChild("HumanoidRootPart")

	local _trove = controller.Trove.new()
	controller._camera_trove = _trove

	local _mouse = MouseModule.new()

	MOUSE_OBJECT = _mouse
	MOUSE_OBJECT.filterDescendants = {Character, workspace.World.Visuals, workspace.World.Live}

	CameraHandler:ToggleShiftLock(SHIFT_LOCK_ON_SPAWN, controller)
	CameraHandler:CreateCameraObject(controller)

	_trove:Add(_humanoid.Died:Connect(function()
		if controller.Character ~= Character then return end

		CameraHandler:OnCharacterRemoved(controller)
	end))

	_trove:BindToRenderStep("CameraOriginUpdate", Enum.RenderPriority.Camera.Value - 1, function(DeltaTime: number)
		stepReturn(DeltaTime)
		CameraHandler:UpdateOrigin(DeltaTime, controller)
	end)

	_trove:BindToRenderStep("CameraOffsetUpdate", Enum.RenderPriority.Camera.Value + 2, function(DeltaTime: number)
		CameraHandler:UpdateCamera(DeltaTime, controller)
	end)
end


--@ Release the per-character render loop and return the pooled origin part.
function CameraHandler:Cleanup(controller)
	_influenceLevel = INFLUENCE_FLOOR
	controller._camera_world_lag = nil

	activeProfile = nil
	activePartner = nil
	unwatchMarkers()

	kickToken += 1

	table.clear(fovHolds)
	table.clear(heightHolds)
	table.clear(lockHolds)
	table.clear(viewHolds)
	table.clear(offsetHolds)
	applyView()

	for _, spring in { punchFov, punchRoll, sceneFov, swayRoll, kickFov, heldFov, sink, dip } do
		spring.Target = 0
		spring.Position = 0
		spring.Velocity = 0
	end

	swayOffset.Target = Vector3.zero
	swayOffset.Position = Vector3.zero
	swayOffset.Velocity = Vector3.zero

	if Camera then
		Camera.FieldOfView = DynamicLibrary.BaseFov
	end

	if controller._camera_trove then
		controller._camera_trove:Destroy()
		controller._camera_trove = nil
	end

	if controller._camera_origin then
		if Camera and Camera.CameraSubject == controller._camera_origin then
			Camera.CameraSubject = controller.Character and controller.Character:FindFirstChildOfClass("Humanoid")
		end
		getOriginCache():ReturnPart(controller._camera_origin)
		controller._camera_origin = nil
	end
end

function CameraHandler:OnCharacterRemoved(controller)
	CameraHandler:ToggleShiftLock(false, controller)
	CameraHandler:Cleanup(controller)
end

function CameraHandler:ShakeCamera(power, decay, amplifier)
	power = math.max(math.floor(tonumber(power) or 1), 1)
	amplifier = tonumber(amplifier) or 1

	shakeSpring.Position += Vector3.new(
		math.random(-power, power) * amplifier,
		math.random(-power, power) * amplifier,
		math.random(-power, power) * amplifier
	)

	shakeSpring.Damper = decay or 0.8
end

--@ A named shape from ShakeLibrary; scale multiplies its Amplifier for a one-off stronger or weaker knock.
function CameraHandler:Shake(name: string, scale: number?)
	local shape = ShakeLibrary.Enabled and ShakeLibrary.Shapes[name]
	if not shape then return end

	CameraHandler:ShakeCamera(
		ShakeLibrary.Steps,
		tonumber(shape.Damper) or 0.8,
		(tonumber(shape.Amplifier) or 0) * (scale or 1)
	)
end

function CameraHandler:Punch(name: string, scale: number?)
	local shape = DynamicLibrary.Punch.Shapes[name]
	if not shape then return end

	scale = scale or 1

	punchFov.Position += (shape.Fov or 0) * scale
	punchRoll.Position += (shape.Roll or 0) * scale * (math.random() < 0.5 and -1 or 1)
end

function CameraHandler:HoldFov(key: any, fov: number?)
	fovHolds[key] = fov

	local total = 0

	for _, held in fovHolds do
		total += held
	end

	heldFov.Target = total
end

--@ Studs the view is lowered while held (negative); the lowest held wins, so a slide out of a crouch doesn't sink twice.
function CameraHandler:HoldHeight(key: any, studs: number?)
	heightHolds[key] = studs

	local lowest = 0

	for _, held in heightHolds do
		lowest = math.min(lowest, held)
	end

	sink.Target = lowest
end

--@ One give of the view, `studs` deep at its lowest, that comes back up on its own.
function CameraHandler:Dip(studs: number)
	dip.Velocity -= studs * dip.Speed * math.exp(1)
end

--@ Studs the view is moved by in its own axes, set anew every frame by whoever moves it (a run, a climb); nil takes it off.
function CameraHandler:HoldOffset(key: any, studs: Vector3?)
	offsetHolds[key] = studs
end

--@ ShiftLock's view without ShiftLock itself: while anything holds it, the mouse turns the camera
--@ from the middle of the screen. Letting go goes back to whatever ShiftLock was.
function CameraHandler:HoldLock(key: any, held: boolean)
	if (lockHolds[key] == true) == held then return end

	lockHolds[key] = if held then true else nil
	applyLock()
end

--@ Letting go pulls the camera back out to the player's own zoom; `shot` makes that a slower, staged move.
function CameraHandler:HoldFirstPerson(key: any, held: boolean, shot: PullBack?)
	if (viewHolds[key] == true) == held then return end

	viewHolds[key] = if held then true else nil
	applyView(shot)
end

function CameraHandler:Kick(name: string)
	local shape = DynamicLibrary.Kick.Shapes[name]
	if not shape then return end

	kickToken += 1
	local token = kickToken

	kickFov.Speed = DynamicLibrary.Kick.RiseSpeed
	kickFov.Target = shape.Fov

	task.delay(shape.Hold, function()
		if token ~= kickToken then return end

		kickFov.Speed = DynamicLibrary.Kick.SettleSpeed
		kickFov.Target = 0
	end)
end

local function sceneProfile(name: string?)
	local key = name or ""
	local cached = sceneProfiles[key]
	if cached then return cached end

	local profile = table.clone(DynamicLibrary.Scene)

	for field, value in (name and DynamicLibrary.Scenes[name]) or {} do
		profile[field] = value
	end

	sceneProfiles[key] = profile
	return profile
end

local function findFocus(controller): (Model?, {}?)
	local character = controller.Character
	local scenes = controller.PairSceneService
	local partner, name = scenes.PartnerOf(character)

	if partner and getTorso(partner) then
		return partner, sceneProfile(name)
	end

	local id = character and character:GetAttribute(scenes.Settings.SceneAttribute)

	if typeof(id) == "string" then
		return nil, sceneProfile(string.match(id, "^(.-)#"))
	end

	return nil, nil
end

local function swayTarget(controller): (Vector3, number)
	local sway = DynamicLibrary.Sway
	local character = controller.Character
	local root = character:FindFirstChild("HumanoidRootPart")
	local torso = character:FindFirstChild("Torso") or character:FindFirstChild("UpperTorso")

	if activeProfile or not root or not torso then return Vector3.zero, 0 end
	if not controller.StatusService:CheckStatuses(character, sway.Statuses) then return Vector3.zero, 0 end

	local joint = root:FindFirstChild("RootJoint") or torso:FindFirstChild("Root")
	local rest = if joint and joint:IsA("Motor6D") and joint.Part0 then joint.Part0.CFrame * joint.C0 * joint.C1:Inverse() else root.CFrame
	local travel = Camera.CFrame:VectorToObjectSpace(torso.Position - rest.Position)
	local offset = Vector3.new(travel.X * sway.Share, travel.Y * sway.Share, travel.Z * sway.Depth)

	if offset.Magnitude > sway.MaxOffset then
		offset = offset.Unit * sway.MaxOffset
	end

	return offset, math.clamp(-travel.X * sway.Roll, -sway.MaxRoll, sway.MaxRoll)
end

function CameraHandler:ToggleShiftLock(state, controller)
	local Character = controller.Character
	local Humanoid = Character and Character:FindFirstChildOfClass("Humanoid")
	local HumanoidRootPart = Character and Character:FindFirstChild("HumanoidRootPart")

	if state and not (Humanoid and HumanoidRootPart) then return end

	shiftLockEnabled = state
	applyLock()

	if state then
		controller.StatusService:SetStatus(Character, 
			"ShiftLock", 
			state
		)

		local free, away = false, 0

		RunService:BindToRenderStep("ShiftLockRotation", Enum.RenderPriority.Camera.Value + 1, function(dt)
			if not (Character.Parent and HumanoidRootPart.Parent) then return end

			if not controller.StatusService:CheckStatuses(Character, {NoRotate = true, IsRagdolled = true, InPairScene = true, InOpening = true})
				and not (controller.StatusService:CheckStatuses(Character, {IsSprinting = true}) 
				and not controller.StatusService:CheckStatuses(Character, {IsAttacking = true})) then

				Humanoid.AutoRotate = false
				
				local rootPos = HumanoidRootPart.Position
				local targetCFrame
	
				local _, camY = Camera.CFrame:ToOrientation()

				if free then
					local _, rootY = HumanoidRootPart.CFrame:ToOrientation()
					away = (rootY - camY + math.pi) % (2 * math.pi) - math.pi
					free = false
				end

				away = if controller.StatusService:CheckStatuses(Character, RETURN_SNAP) then 0 else away * math.exp(-RETURN_RATE * dt)
				targetCFrame = CFrame.new(rootPos) * CFrame.Angles(0, camY + away, 0)
				
				if USE_SMOOTH_ROTATION then
					_, camY = Camera.CFrame:ToOrientation()
					targetCFrame = CFrame.new(HumanoidRootPart.Position) * CFrame.Angles(0, camY, 0)	
					HumanoidRootPart.CFrame = HumanoidRootPart.CFrame:Lerp(targetCFrame, math.min(1, dt * ROTATION_SPEED * 2))		
				else
					HumanoidRootPart.CFrame = targetCFrame	
				end	
			else
				free = true
				Humanoid.AutoRotate = true
			end
		end)
	else
		RunService:UnbindFromRenderStep("ShiftLockRotation")

		if Character then
			controller.StatusService:SetStatus(Character,
				"ShiftLock",
				nil
			)
		end

		if Humanoid then
			Humanoid.AutoRotate = true
		end
	end
end

local function applyHeight(humanoid: Humanoid)
	local offset = sink.Position + dip.Position

	if math.abs(offset) < 1e-3 then
		offset = 0
	end

	if math.abs(humanoid.CameraOffset.Y - offset) > 1e-3 or (offset == 0 and humanoid.CameraOffset.Y ~= 0) then
		humanoid.CameraOffset = Vector3.new(0, offset, 0)
	end
end

function CameraHandler:IsShiftLockEnabled()
	return shiftLockEnabled
end

function CameraHandler:UpdateOrigin(DeltaTime, controller)
	local origin = controller._camera_origin
	local Character = controller.Character

	local Humanoid = Character and Character:FindFirstChildOfClass("Humanoid")

	if Humanoid then
		applyHeight(Humanoid)
	end

	if not (origin and Character and Humanoid) then
		controller._camera_world_lag = Vector3.zero
		return
	end

	local torso = getTorso(Character)
	if not torso then
		controller._camera_world_lag = Vector3.zero
		return
	end

	local status = controller.StatusService
	local root = Character:FindFirstChild("HumanoidRootPart") or torso
	local partner, profile = findFocus(controller)
	local previous = activeProfile

	if profile ~= previous or partner ~= activePartner then
		activeProfile = profile
		activePartner = partner
		sceneFov.Speed = if profile then DynamicLibrary.FovSpeed else DynamicLibrary.ReturnFovSpeed

		if profile then
			watchMarkers({ Character, partner }, profile)
		else
			unwatchMarkers()
		end

		if profile and not previous and profile.EnterPunch then
			CameraHandler:Punch(profile.EnterPunch)
		end
	end

	local height = Vector3.new(0, DynamicLibrary.Height, 0)
	local home = root.Position + height
	local target = home

	if partner then
		target = torso.Position:Lerp(getTorso(partner).Position, profile.Blend) + height
	elseif profile then
		target = torso.Position + height
	end

	local returning = Camera.CameraSubject == origin and (origin.Position - home).Magnitude > DynamicLibrary.SettleDistance
	local onOrigin = profile ~= nil or returning
	local followSpeed = if profile then profile.FollowSpeed elseif returning then DynamicLibrary.ReturnSpeed else ORIGIN_FOLLOW_SPEED

	local gated = Humanoid.FloorMaterial ~= Enum.Material.Air
		and (
			status:CheckStatuses(Character, { IsAttacking = true })
			or status:CheckStatuses(Character, { IsCrouching = true })
			or status:CheckStatuses(Character, { IsSliding = true })
			or status:CheckStatuses(Character, { DiveDirection = "S" })
		)

	_influenceLevel = _influenceLevel + ((gated and 1 or INFLUENCE_FLOOR) - _influenceLevel) * math.min(1, DeltaTime * INFLUENCE_BLEND)

	origin.CFrame = origin.CFrame:Lerp(CFrame.new(target), math.min(1, DeltaTime * followSpeed))

	local subject = if onOrigin then origin elseif USE_DYNAMIC_INFLUENCE then torso else Humanoid

	if Camera and Camera.CameraSubject ~= subject then
		Camera.CameraSubject = subject
	end

	controller._camera_world_lag = home - origin.Position
end

function CameraHandler:UpdateCamera(DeltaTime, controller)
	if not (Camera and controller.Character) then
		return
	end

	--@ Roblox's camera freezes the cursor where it is on every frame right click is held
	if next(lockHolds) ~= nil then
		UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
	end

	local drift = Vector3.zero
	local worldLag = controller._camera_world_lag

	if worldLag and USE_DYNAMIC_INFLUENCE then
		local localLag = Camera.CFrame:VectorToObjectSpace(worldLag) * DRIFT_STRENGTH * _influenceLevel
		drift = Vector3.new(localLag.X, localLag.Y, 0)

		if drift.Magnitude > DRIFT_MAX then
			drift = drift.Unit * DRIFT_MAX
		end
	end

	sceneFov.Target = activeProfile and activeProfile.Fov or 0

	local swayTo, rollTo = swayTarget(controller)

	swayOffset.Target = swayTo
	swayRoll.Target = rollTo

	local totalOffset = CameraHandler.cameraOffsetSpring.Position + shakeSpring.Position + drift + swayOffset.Position + heldOffset()

	Camera.CFrame = Camera.CFrame
		* CFrame.new(totalOffset)
		* CFrame.Angles(0, 0, math.rad(punchRoll.Position + swayRoll.Position))
		+ Vector3.new(0, (USE_DYNAMIC_INFLUENCE and SUBJECT_HEIGHT_OFFSET or 0) + (if viewReturn then viewReturn.Lift else 0), 0)

	Camera.FieldOfView = DynamicLibrary.BaseFov + sceneFov.Position + punchFov.Position + kickFov.Position + heldFov.Position
		+ (if viewReturn then viewReturn.Fov else 0)
end

return CameraHandler
