local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Jloader = require(ReplicatedStorage:WaitForChild("JLoader"))
local AnimationVisualsHandler = Jloader.CreateHandler({ Name = script.Name })

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Config = require("@self/Config")

local GlobalFunctions = Jloader.GlobalFunctions

local visualsById = {}
local cutters: { [string]: boolean } = {}
local watched = setmetatable({}, { __mode = "k" })

local function find(root: Instance, path: { string }): Instance?
	local found = root

	for _, segment in path do
		found = found and found:FindFirstChild(segment)
	end

	return found
end

local function idOf(animationId: string?): string?
	return animationId and string.match(animationId, "(%d+)%D*$")
end

local function index()
	local library = find(ReplicatedStorage, Config.Animations)
	if not library then return end

	for _, name in Config.Airborne.CutBy do
		local animation = library:FindFirstChild(name, true)
		local id = animation and animation:IsA("Animation") and idOf(animation.AnimationId)

		if id then
			cutters[id] = true
		end
	end

	for _, source in { Config.Visuals, Config.Sounds } do
		for name, entries in source do
			local animation = library:FindFirstChild(name, true)
			local id = animation and animation:IsA("Animation") and idOf(animation.AnimationId)
			if not id then continue end

			local list = visualsById[id]

			if not list then
				list = {}
				visualsById[id] = list
			end

			for _, entry in entries do
				table.insert(list, entry)
			end
		end
	end
end

local function anchorOf(character: Model): CFrame?
	local anchor = character:GetAttribute(Config.AnchorAttribute)
	if typeof(anchor) == "CFrame" then return anchor end

	local root = character:FindFirstChild("HumanoidRootPart")
	return root and root.CFrame
end

local function template(name: string): Instance?
	local holder = find(ReplicatedStorage, Config.Assets)
	holder = holder and holder:FindFirstChild(name)

	return holder and holder:FindFirstChild(name)
end

local function ignoreList(): { Instance }
	local list = {}

	for _, path in { Config.LivePath, Config.Parent } do
		local found = find(workspace, path)

		if found then
			table.insert(list, found)
		end
	end

	return list
end

local function torsoOf(character: Model): BasePart?
	for _, name in Config.TorsoParts do
		local part = character:FindFirstChild(name)
		if part and part:IsA("BasePart") then return part end
	end

	return nil
end

local function travelFrame(character: Model): CFrame?
	local root = character:FindFirstChild("HumanoidRootPart")
	if not root then return nil end

	local position = (torsoOf(character) or root).Position
	local velocity = root.AssemblyLinearVelocity
	local fallback = root.CFrame.LookVector
	local direction = if velocity.Magnitude > 1 then velocity.Unit else fallback
	local up = if math.abs(direction.Y) > 0.98 then fallback else Vector3.yAxis

	return CFrame.lookAt(position, position + direction, up)
end

local function holdWhileAirborne(effect, character: Model, follow: boolean?)
	local airborne = Config.Airborne
	local root = character:FindFirstChild("HumanoidRootPart")
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignoreList()

	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
	local began = os.clock()
	local fade = airborne.Fade
	local cut = false
	local landed
	local connection

	local clips = animator and animator.AnimationPlayed:Connect(function(track)
		if track.Animation and cutters[idOf(track.Animation.AnimationId) or ""] then
			cut = true
		end
	end)

	connection = RunService.Heartbeat:Connect(function()
		local now = os.clock()
		local alive = root ~= nil and root.Parent ~= nil and effect.Effect ~= nil and effect.Effect.Parent ~= nil

		if follow and alive and not cut then
			local cframe = travelFrame(character)

			if cframe then
				effect:SetCFrame(cframe)
			end
		end

		if not landed then
			local elapsed = now - began
			local grounded = cut or alive and elapsed >= airborne.MinTime
				and workspace:Raycast(root.Position, Vector3.new(0, -airborne.GroundDistance, 0), params) ~= nil

			if alive and not grounded and elapsed < airborne.MaxTime then return end

			landed = now
			fade = if cut then airborne.CutFade else airborne.Fade
			effect:FadeOutParticles(fade)
		end

		if alive and now - landed < fade then return end

		connection:Disconnect()

		if clips then
			clips:Disconnect()
		end

		effect:Toggle(false)
		effect:SetRemoval(airborne.Linger)
	end)
end

local function mount(entry, host: Model)
	local holder = find(ReplicatedStorage, Config.Assets)
	local source = holder and holder:FindFirstChild(entry.Effect)
	source = source and source:FindFirstChild(entry.Mount)

	local limb = if entry.On then host:FindFirstChild(entry.On) else torsoOf(host)
	if not source or not limb then return end

	local mounted = source:Clone()
	mounted.Parent = limb

	GlobalFunctions.ForgeVFX.emit(mounted)
	task.delay(Config.Lifetime, mounted.Destroy, mounted)
end

local function sound(entry, character: Model): Sound?
	local host = character

	if entry.Anchor == "Partner" then
		host = GlobalFunctions.PairSceneService.PartnerOf(character)
		if not host then return nil end
	end

	local root = host:FindFirstChild("HumanoidRootPart")
	if not root then return nil end

	return GlobalFunctions.SoundService:TryPlay(entry.Sound, { Parent = root, Number = entry.Number, Gain = entry.Gain })
end

local function emit(entry, character: Model, start: CFrame?)
	local host = character

	if entry.Anchor == "Partner" then
		host = GlobalFunctions.PairSceneService.PartnerOf(character)
		if not host then return end
	end

	if entry.Mount then
		mount(entry, host)
		return
	end

	local source = template(entry.Effect)
	if not source then return end

	local cframe = if entry.Anchor == "Start" then start elseif entry.Follow then travelFrame(host) else anchorOf(host)
	if not cframe then return end

	local effect = GlobalFunctions.EffectService.new({ Effect = source })

	GlobalFunctions.Afterimage.Recolor(effect.Effect, host)
	effect:SetCFrame(cframe)
	effect:SetParent(find(workspace, Config.Parent) or workspace)

	local root = host:FindFirstChild("HumanoidRootPart")

	if entry.Attach and root then
		effect:Weld(root)
	end

	if entry.Airborne then
		holdWhileAirborne(effect, host, entry.Follow)
		return
	end

	GlobalFunctions.ForgeVFX.emit(effect.Effect)
	effect:SetRemoval(Config.Lifetime)
end

--@ What a clip joined part way is taken to have played: everything it is past, but for the last cue of each entry
local function joined(pending: { { Entry: any, Time: number } }, position: number): { [any]: boolean }
	local fired: { [any]: boolean } = {}
	local latest: { [any]: any } = {}

	for _, event in pending do
		if event.Time > position then continue end

		local before = latest[event.Entry]
		local later = if before and before.Time > event.Time then before else event

		fired[event] = true
		latest[event.Entry] = later
	end

	for entry, event in latest do
		fired[event] = nil

		for _, other in pending do
			if other.Entry == entry and other.Time > position and other.Time - position < Config.Joined then
				fired[event] = true
			end
		end
	end

	return fired
end

local function onTrack(character: Model, track: AnimationTrack)
	local animation = track.Animation
	local entries = animation and visualsById[idOf(animation.AnimationId)]
	if not entries then return end

	local start = anchorOf(character)
	local root = character:FindFirstChild("HumanoidRootPart")
	local connections = {}
	local pending = {}
	local held: { [any]: Sound } = {}
	local rise = -math.huge
	local full

	local function holdForScene(playing: Sound)
		local seen = false
		local connection

		connection = RunService.Heartbeat:Connect(function()
			local inScene = character.Parent ~= nil and GlobalFunctions.PairSceneService.IsInScene(character)
			seen = seen or inScene

			local over = if seen then not inScene else not track.IsPlaying
			if playing.Parent and playing.IsPlaying and not over then return end

			connection:Disconnect()

			if over and playing.Parent then
				GlobalFunctions.SoundService:Stop(playing, Config.HoldFade)
			end
		end)
	end

	local function hold(entry)
		local playing = sound(entry, character)
		if not playing then return end

		if entry.Hold == "Scene" then
			holdForScene(playing)
			return
		end

		local previous = held[entry]
		if previous then
			GlobalFunctions.SoundService:Stop(previous, entry.Fade or Config.HoldFade)
		end

		held[entry] = playing
	end

	local function fire(entry)
		if track.WeightTarget < Config.MinWeight then return end
		if entry.InScene and not GlobalFunctions.PairSceneService.IsInScene(character) then return end

		if entry.Kick then
			local camera = character == Players.LocalPlayer.Character and Jloader.GetHandler("CameraHandler")

			if camera and camera.Kick then
				camera:Kick(entry.Kick)
			end

			return
		end

		if entry.Sound and entry.Hold then
			hold(entry)
		elseif entry.Sound then
			sound(entry, character)
		end

		if entry.Effect then
			emit(entry, character, start)
		end
	end

	local function judge(position: number)
		if full ~= nil then return end

		if root and root.Parent then
			rise = math.max(rise, root.AssemblyLinearVelocity.Y)
		end

		if rise >= Config.FullJump.MinRise then
			full = true
		elseif position >= Config.FullJump.Window then
			full = false
		end
	end

	for _, entry in entries do
		if entry.Hold and not entry.Marker and entry.At == nil then
			fire(entry)
		elseif entry.Marker then
			table.insert(connections, track:GetMarkerReachedSignal(entry.Marker):Connect(function()
				fire(entry)
			end))
		elseif entry.At then
			for _, time in if typeof(entry.At) == "table" then entry.At else { entry.At } do
				table.insert(pending, { Entry = entry, Time = time })
			end
		end
	end

	if #pending > 0 then
		local fired = {}
		local last: number? = nil

		table.insert(connections, RunService.Heartbeat:Connect(function()
			local position = track.TimePosition

			if not last and not track.Looped then
				fired = joined(pending, position)
			elseif not last then
				for _, event in pending do
					fired[event] = position - event.Time > Config.Passed --@ A loop entered part way in has not just played what comes before
				end
			elseif last and position < last then
				table.clear(fired)
			end

			last = position
			judge(position)

			for _, event in pending do
				if fired[event] or position < event.Time then continue end
				if event.Entry.FullJump and full == nil then continue end

				fired[event] = true

				if full ~= false or not event.Entry.FullJump then
					fire(event.Entry)
				end
			end
		end))
	end

	table.insert(connections, track.Stopped:Connect(function()
		for _, connection in connections do
			connection:Disconnect()
		end

		for entry, playing in held do
			GlobalFunctions.SoundService:Stop(playing, entry.Fade or Config.HoldFade)
		end

		table.clear(held)
	end))
end

local function watch(character: Instance)
	if watched[character] or not character:IsA("Model") then return end

	local humanoid = character:FindFirstChildOfClass("Humanoid") or character:WaitForChild("Humanoid", 5)
	local animator = humanoid and (humanoid:FindFirstChildOfClass("Animator") or humanoid:WaitForChild("Animator", 5))

	if not animator or watched[character] then return end

	watched[character] = animator.AnimationPlayed:Connect(function(track)
		onTrack(character, track)
	end)
end

function AnimationVisualsHandler:Load()
	index()

	task.spawn(function()
		local live = workspace

		for _, segment in Config.LivePath do
			live = live:WaitForChild(segment)
		end

		for _, character in live:GetChildren() do
			task.spawn(watch, character)
		end

		live.ChildAdded:Connect(function(character)
			task.spawn(watch, character)
		end)
	end)
end

return AnimationVisualsHandler
