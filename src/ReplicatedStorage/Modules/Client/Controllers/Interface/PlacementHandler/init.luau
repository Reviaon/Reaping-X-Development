--[[@
	**PlacementHandler**: while the player holds a placeable, a ghost of it follows the mouse over the world
	- **Ghost** is the model in Neon, mint where it fits and salmon where it doesn't (`Config.Ghost`)
	- **Aim** lays it on the surface under the mouse, settled on its footprint's corners and turned with the camera; tapping `R` turns it a step, holding it spins it slowly
	- **Follow** lags it behind the mouse and tips it back a little when it's yanked, braked or swung round
	- **Clicking** asks `PlacementService` to put it down where the ghost is headed, if that fits; the server checks again
	- **Landing** plays on every client as something is put down: it drops from just above its spot and shakes as it touches down
]]
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Jloader = require("@game/ReplicatedStorage/JLoader")
local PlacementHandler = Jloader.CreateHandler({ Name = script.Name })

local GearService = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Character/GearService")
local PlacementRules = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/PlacementRules")

local Aim = require("@self/Aim")
local Config = require("@self/Config")
local Follow = require("@self/Follow")
local Ghost = require("@self/Ghost")
local Landing = require("@self/Landing")
local Types = require("@self/Types")

local player = Players.LocalPlayer
local session: Types.Session? = nil
local relay = nil
local started = false

local function service()
	relay = relay or Jloader.GetService("PlacementService")
	return relay
end

local function root(): BasePart?
	local character = player.Character
	local part = character and character:FindFirstChild("HumanoidRootPart")
	return if part and part:IsA("BasePart") then part else nil
end

local function stop()
	local current = session
	if not current then return end

	session = nil

	for _, connection in current.Connections do
		connection:Disconnect()
	end

	current.Ghost:Destroy()

	local character = player.Character

	if character and not PlacementRules.Held(character) then
		character:SetAttribute(PlacementRules.Config.Status, nil)
	end
end

local function step(current: Types.Session, dt: number)
	local character = player.Character
	local body = root()
	if not character or not body then return end

	local heldAt = current.TurnHeldAt

	if heldAt and os.clock() - heldAt >= Config.Turn.Hold then
		current.Turn += math.rad(Config.Turn.Spin) * dt
	end

	local target = Aim.Target(current.Spec, current.Footprint, current.Turn, { character, current.Ghost })

	if target then
		current.Target = target
		current.Problem = PlacementRules.Problem(current.Name, PlacementRules.Pivot(target, current.Footprint), body.Position)
	end

	local aimed = current.Target
	if not aimed then return end

	local shown = Follow.Step(current.Motion, aimed, dt)
	current.Ghost:PivotTo(PlacementRules.Pivot(shown, current.Footprint))
	Ghost.Show(current.Ghost)

	local fits = current.Problem == nil

	if current.Painted ~= fits then
		current.Painted = fits
		Ghost.Paint(current.Ghost, fits)
	end
end

local function place(current: Types.Session)
	local target = current.Target
	if not target or current.Problem then return end

	local now = os.clock()
	if now - current.SentAt < Config.Cooldown then return end

	current.SentAt = now
	service().RequestPlace:Fire(PlacementRules.Pivot(target, current.Footprint))
end

local function start(character: Model, tool: Tool, name: string)
	local spec = PlacementRules.Spec(name)
	local template = PlacementRules.Template(name)
	if not spec or not template then return end

	local current: Types.Session = {
		Tool = tool,
		Name = name,
		Spec = spec,
		Footprint = PlacementRules.Footprint(template),
		Ghost = Ghost.Make(template),
		Motion = Follow.New(),
		Turn = 0,
		SentAt = 0,
		Connections = {},
	}

	session = current
	character:SetAttribute(PlacementRules.Config.Status, true)

	table.insert(current.Connections, tool.Activated:Connect(function()
		place(current)
	end))

	table.insert(current.Connections, UserInputService.InputBegan:Connect(function(input: InputObject, processed: boolean)
		if processed or input.KeyCode ~= Config.Turn.Key then return end
		current.TurnHeldAt = os.clock()
	end))

	table.insert(current.Connections, UserInputService.InputEnded:Connect(function(input: InputObject)
		local heldAt = current.TurnHeldAt
		if input.KeyCode ~= Config.Turn.Key or not heldAt then return end

		current.TurnHeldAt = nil

		if os.clock() - heldAt < Config.Turn.Hold then
			current.Turn += math.rad(Config.Turn.Step)
		end
	end))

	table.insert(current.Connections, RunService.RenderStepped:Connect(function(dt: number)
		step(current, dt)
	end))
end

local function refresh()
	local character = player.Character
	local tool, name = nil, nil

	if character then
		tool, name = PlacementRules.Held(character)
	end

	if session and session.Tool == tool then return end

	stop()

	if character and tool and name then
		start(character, tool, name)
	end
end

function PlacementHandler:Load()
	if started then return end
	started = true

	GearService.Carried.Track(player, refresh)
	task.spawn(Landing.Follow)
end

return PlacementHandler
