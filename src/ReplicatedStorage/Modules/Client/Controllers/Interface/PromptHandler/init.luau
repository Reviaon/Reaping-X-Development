--[[@
	**PromptHandler**: draws every interaction made with `Prompts`, in place of Roblox's own look
	- **Close by**, an item that can be used has an empty ring over it (Roblox's prompt indicator); **in reach** the same ring opens into a key
	- **The nearest** this player can't use but is told why (`Prompts.Refuse`) is shown dimmed with the reason, when nothing usable is in reach
	- **Roblox decides** what is in reach, which one the key belongs to, and when it is used; this only draws it (`View`) and closes the cursor in on it
]]
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Jloader = require("@game/ReplicatedStorage/JLoader")
local PromptHandler = Jloader.CreateHandler({ Name = script.Name })

local Prompts = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Interface/Prompts")

local Config = require("@self/Config")
local Key = require("@self/Key")
local Screen = require("@self/Screen")
local Types = require("@self/Types")
local View = require("@self/View")

local views: { [ProximityPrompt]: any } = {}
local refused: ProximityPrompt? = nil
local key: any = nil --@ The view whose key was open last frame
local lookedAt = 0
local started = false

local function viewOf(prompt: ProximityPrompt): any
	local view = views[prompt]

	if not view then
		view = View.new(Screen.Gui(), prompt)
		views[prompt] = view
	end

	return view
end

local function mark(prompt: ProximityPrompt, field: string, value: any)
	if prompt.Style ~= Enum.ProximityPromptStyle.Custom then return end

	local view = if value then viewOf(prompt) else views[prompt]

	if view then
		view[field] = value
	end
end

local function rootAt(): Vector3?
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")

	return if root and root:IsA("BasePart") then root.Position else nil
end

local function nearestRefused(from: Vector3): ProximityPrompt?
	local nearest: ProximityPrompt?, distance = nil, math.huge

	for _, prompt in CollectionService:GetTagged(Prompts.Config.Refused) do
		if not prompt:IsA("ProximityPrompt") then continue end

		local at = Prompts.Place(prompt)
		local gap = if at then (at - from).Magnitude else math.huge

		if gap <= prompt.MaxActivationDistance and gap < distance then
			nearest, distance = prompt, gap
		end
	end

	return nearest
end

local function refuse()
	local from = rootAt()
	local usable = false

	for _, view in views do
		usable = usable or view.Reach
	end

	local found = if from and not usable then nearestRefused(from) else nil

	if refused and refused ~= found then
		mark(refused, "Refusal", nil)
	end

	if found then
		mark(found, "Refusal", Prompts.Refusal(found))
	end

	refused = found
end

local function rank()
	local from = rootAt()
	if not from then return end

	local near = {}

	for _, view in views do
		local at = view.Near and Prompts.Place(view.Prompt)
		view.Ranked = false

		if at then
			table.insert(near, { View = view, Gap = (at - from).Magnitude })
		end
	end

	table.sort(near, function(a, b)
		return a.Gap < b.Gap
	end)

	for index = 1, math.min(#near, Config.Most) do
		near[index].View.Ranked = true
	end
end

local function step(dt: number)
	local camera = workspace.CurrentCamera
	if not camera then return end

	local now = os.clock()

	if now - lookedAt >= Config.Refused.Every then
		lookedAt = now
		refuse()
		rank()
	end

	if not next(views) then return end

	local size = camera.ViewportSize
	local input = UserInputService.PreferredInput
	local frame: Types.Frame = {
		Delta = dt,
		Now = now,
		Unit = Screen.Unit(size),
		Camera = camera,
		Size = size,
		Input = input,
		Mouse = if input == (Enum :: any).PreferredInput.KeyboardAndMouse then UserInputService:GetMouseLocation() else nil,
		Key = key,
	}
	local over, covered = false, false
	key = nil

	for prompt, view in views do
		if view:Step(frame) then
			over, covered = over or view.Over, covered or view.Covered
			key = if view.Usable then view else key
		else
			view:Destroy()
			views[prompt] = nil
		end
	end

	if over then
		Jloader.GetHandler("CursorHandler"):Over(covered)
	end
end

local function mine(use: (view: any) -> ()): (ProximityPrompt, Player) -> ()
	return function(prompt, by)
		local view = by == Players.LocalPlayer and views[prompt]

		if view then
			use(view)
		end
	end
end

function PromptHandler:Load()
	if started then return end
	started = true

	local service = ProximityPromptService :: any

	service.PromptShown:Connect(function(prompt: ProximityPrompt)
		mark(prompt, "Reach", true)
	end)

	service.PromptHidden:Connect(function(prompt: ProximityPrompt)
		mark(prompt, "Reach", false)
	end)

	service.IndicatorShown:Connect(function(prompt: ProximityPrompt)
		mark(prompt, "Near", true)
	end)

	service.IndicatorHidden:Connect(function(prompt: ProximityPrompt)
		mark(prompt, "Near", false)
	end)

	service.PromptButtonHoldBegan:Connect(mine(function(view)
		view:Hold(true)
	end))

	service.PromptButtonHoldEnded:Connect(mine(function(view)
		view:Hold(false)
	end))

	service.PromptTriggered:Connect(mine(function(view)
		view:Used()
	end))

	RunService:BindToRenderStep(Config.Step, Config.Priority, step)
	task.spawn(Key.Wear)
end

return PromptHandler
