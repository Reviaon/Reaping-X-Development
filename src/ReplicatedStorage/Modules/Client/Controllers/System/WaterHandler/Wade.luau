local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Jloader = require("@game/ReplicatedStorage/JLoader")
local Config = require("./Config")
local Types = require("./Types")

local Wade = {}

local random = Random.new()
local template: Attachment? = nil
local worn: Types.Wear? = nil
local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude
local excluded: Model? = nil

local function body(): (Model?, Humanoid?, BasePart?)
	local character = Players.LocalPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = humanoid and humanoid.RootPart

	if character and humanoid and root then
		return character, humanoid, root
	end

	return nil, nil, nil
end

local function walking(humanoid: Humanoid): boolean
	return humanoid.MoveDirection.Magnitude > 0 and humanoid.FloorMaterial ~= Enum.Material.Air
end

local function surface(character: Model, root: BasePart): Vector3?
	if excluded ~= character then
		params.FilterDescendantsInstances = { character }
		excluded = character
	end

	local hit = workspace:Raycast(root.Position, Vector3.new(0, -Config.Wade.Reach, 0), params)

	return if hit and Jloader.GlobalFunctions.Water.Is(hit.Instance) then hit.Position else nil
end

local function carry(entry: Types.WearSound, volume: number, over: number, thenStop: boolean)
	if entry.Tween then
		entry.Tween:Cancel()
	end

	local tween = TweenService:Create(entry.Sound, TweenInfo.new(over, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), { Volume = volume })
	entry.Tween = tween

	if thenStop then
		tween.Completed:Once(function(state)
			if state == Enum.PlaybackState.Completed and entry.Tween == tween then
				entry.Sound:Stop()
			end
		end)
	end

	tween:Play()
end

local function strip()
	local current = worn
	if not current then return end

	for _, entry in current.Sounds do
		if entry.Tween then
			entry.Tween:Cancel()
		end
	end

	current.Attachment:Destroy()
	worn = nil
end

local function wear(root: BasePart): Types.Wear?
	if worn and worn.Root == root and worn.Attachment.Parent == root then
		return worn
	end

	strip()

	if not template then return nil end

	local attachment = template:Clone()
	local emitters, sounds = {}, {}

	for _, child in attachment:GetDescendants() do
		if child:IsA("ParticleEmitter") and child.Enabled then
			child.Enabled = false
			table.insert(emitters, child)
		elseif child:IsA("Sound") then
			table.insert(sounds, { Sound = child, Volume = child.Volume, Speed = child.PlaybackSpeed })
			child.Volume = 0
		end
	end

	attachment.Parent = root

	local made: Types.Wear = {
		Root = root,
		Attachment = attachment,
		Rest = attachment.Position,
		Emitters = emitters,
		Sounds = sounds,
		Active = false,
	}

	worn = made

	return made
end

local function switch(current: Types.Wear, on: boolean)
	if current.Active == on then return end

	current.Active = on

	for _, emitter in current.Emitters do
		emitter.Enabled = on and Config.Wade.Spray
	end

	for _, entry in current.Sounds do
		if on then
			if not entry.Sound.IsPlaying then
				entry.Sound.PlaybackSpeed = entry.Speed * random:NextNumber(Config.Wade.Pitch.Min, Config.Wade.Pitch.Max)
				entry.Sound:Play()
			end

			carry(entry, entry.Volume, Config.Wade.FadeIn, false)
		else
			carry(entry, 0, Config.Wade.FadeOut, true)
		end
	end
end

local function tick()
	local character, humanoid, root = body()

	if not character or not humanoid or not root then
		strip()
		return
	end

	local at = surface(character, root)

	if at and walking(humanoid) and not Jloader.GlobalFunctions.Water.Dry(character) then
		local current = wear(root)
		if not current then return end

		current.Attachment.Position = Vector3.new(current.Rest.X, at.Y - root.Position.Y, current.Rest.Z)
		switch(current, true)
	elseif worn then
		switch(worn, false)
	end
end

local function crest(character: Instance, leg: BasePart)
	local settings = Config.Wade
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = humanoid and humanoid.RootPart
	if not root or Jloader.GlobalFunctions.Water.Dry(character) then return end

	local travel = root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)
	if travel.Magnitude < settings.CrestSpeed then return end

	local tip = (leg.CFrame * CFrame.new(0, -leg.Size.Y / 2, 0)).Position
	local surface, _, depth = Jloader.GlobalFunctions.Water.At(tip, 0)
	if not surface or not depth or depth <= 0 then return end

	Jloader.GlobalFunctions.Ripples.Emit(settings.Crest, Vector3.new(tip.X, surface, tip.Z), travel, { Anchor = root })
end

local function listen()
	local steps = Jloader.GetHandler(Config.Wade.Steps)
	local planted = steps and steps.Planted

	if not planted then
		warn(`[WaterHandler] No {Config.Wade.Steps}.Planted, so wading draws no crests`)
		return
	end

	planted:Connect(crest)
end

function Wade.Run()
	task.spawn(listen)

	task.spawn(function()
		local found: Instance? = ReplicatedStorage

		for _, segment in Config.Wade.Effect do
			found = found and found:WaitForChild(segment, Config.Wade.Timeout)
		end

		if not found or not found:IsA("Attachment") then
			warn(`[WaterHandler] No {table.concat(Config.Wade.Effect, ".")} attachment, so wading is silent`)
			return
		end

		template = found

		local due = 0

		RunService.Heartbeat:Connect(function(delta)
			due -= delta
			if due > 0 then return end

			due = Config.Wade.Interval
			tick()
		end)
	end)
end

return Wade
