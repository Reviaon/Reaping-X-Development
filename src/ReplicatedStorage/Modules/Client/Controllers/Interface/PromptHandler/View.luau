--[[@
	**View**: one prompt on screen, from the empty ring to the key and away again
	- **What it is** is set from outside (`Near`, `Reach`, `Refusal`); every frame it eases to that, so nothing is ever swapped
	- **Words** show while the mouse is by the item or its key, while it is held, and always on gamepad and touch
	- **Gone:** when nothing holds it up it fades where it was last seen, even if its item was taken, and `Step` returns false
]]
local Players = game:GetService("Players")

local Prompts = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Interface/Prompts")

local Caption = require("./Caption")
local Config = require("./Config")
local Face = require("./Face")
local Key = require("./Key")
local Motion = require("../CursorHandler/Motion")
local Touch = require("./Touch")
local Types = require("./Types")

local View = {}
View.__index = View

local function approach(from: number, to: number, seconds: number, dt: number): number
	return if from < to then math.min(from + dt / seconds, to) else math.max(from - dt / seconds, to)
end

function View.new(parent: Instance, prompt: ProximityPrompt): any
	local root = Instance.new("Frame")
	root.Name = "Prompt"
	root.BackgroundTransparency = 1
	root.Size = UDim2.fromOffset(0, 0)
	root.Visible = false
	root.Parent = parent

	return setmetatable({
		Prompt = prompt,
		Root = root,
		Key = Key.new(root),
		Caption = Caption.new(root),
		Button = Touch.new(root, prompt),
		Near = false,
		Reach = false,
		Refusal = nil,
		Ranked = true,
		Seen = true,
		LookedAt = 0,
		PressedUntil = 0,
		Shown = 0,
		Open = 0,
		Focus = 0,
		Press = 0,
		Progress = 0,
		Dim = 1,
		Said = nil,
		Over = false,
		Covered = false,
		Usable = false,
		Spot = nil,
		At = nil,
	}, View)
end

function View.Destroy(self: any)
	self.Root:Destroy()
end

function View.Hold(self: any, holding: boolean)
	self.HeldAt = if holding then os.clock() else nil
end

function View.Used(self: any)
	self.HeldAt = nil
	self.Taken = true
	self.PressedUntil = os.clock() + Config.Seconds.Press + 0.025
end

local function phrase(self: any): Types.Phrase
	local refusal: Prompts.Refusal? = self.Said
	if refusal then return refusal end

	local prompt: ProximityPrompt = self.Prompt
	local action = prompt.ActionText

	if prompt.HoldDuration > 0 and action ~= "" then
		action = `{Config.Caption.Hold} {string.lower(string.sub(action, 1, 1))}{string.sub(action, 2)}`
	end

	return { Text = if prompt.ObjectText == "" then action else `{action} {prompt.ObjectText}` }
end

local function visible(self: any, frame: Types.Frame): boolean
	if frame.Now - self.LookedAt < Config.Sight.Every then return self.Seen end
	self.LookedAt = frame.Now

	local params = RaycastParams.new()
	params.RespectCanCollide = true
	params.FilterDescendantsInstances = { Players.LocalPlayer.Character :: any }

	local from = frame.Camera.CFrame.Position
	local hit = workspace:Raycast(from, self.At - from, params)

	self.Seen = hit == nil or (hit.Position - self.At).Magnitude <= Config.Sight.Slack

	return self.Seen
end

local function crowded(self: any, frame: Types.Frame, spot: Vector2): boolean
	local key = frame.Key
	if not key or key == self or not key.Spot then return false end

	local gap = (spot - key.Spot) / frame.Unit

	return math.abs(gap.X) < Config.Clear.X and math.abs(gap.Y) < Config.Clear.Y
end

local function progress(self: any, frame: Types.Frame)
	local held: number? = self.HeldAt

	if held then
		self.Progress = math.clamp((frame.Now - held) / math.max(self.Prompt.HoldDuration, 0.01), 0, 1)
	elseif frame.Now >= self.PressedUntil then
		self.Progress = approach(self.Progress, 0, Config.Seconds.Unwind, frame.Delta)
	end
end

local function focus(self: any, frame: Types.Frame, item: Vector2, key: Vector2): boolean
	local mouse = frame.Mouse
	if not mouse then return true end

	local gap = math.min((mouse - item).Magnitude, (mouse - key).Magnitude) / frame.Unit
	self.Over = self.Reach and gap <= Config.Focus.Over
	self.Covered = self.Over and (mouse - key).Magnitude / frame.Unit <= Config.Focus.Key

	return gap <= Config.Focus.Read
end

function View.Step(self: any, frame: Types.Frame): boolean
	local seconds = Config.Seconds
	local dt = frame.Delta
	local place = Prompts.Place(self.Prompt)
	local pressed = frame.Now < self.PressedUntil

	self.At = place or self.At
	self.Over, self.Covered = false, false
	self.Usable = place ~= nil and (self.Reach or self.Refusal ~= nil)
	if not self.At then return false end

	local unit = frame.Unit
	local offset = self.Prompt.UIOffset
	local point, ahead = frame.Camera:WorldToViewportPoint(self.At)
	local item = Vector2.new(point.X, point.Y)
	local rest = item + Vector2.new(offset.X, -offset.Y - Config.Lift * unit)
	self.Spot = if ahead then rest else nil

	local usable: boolean = self.Usable
	local ringed = place ~= nil and self.Near and self.Ranked and not crowded(self, frame, rest) and visible(self, frame)
	local up = pressed or usable or ringed

	if self.Reach and not pressed then
		self.Taken = false
	end

	if self.Refusal or self.Reach or ringed then
		self.Said = self.Refusal
	end

	self.Shown = approach(self.Shown, if up then 1 else 0, seconds.Fade, dt)
	if self.Shown <= 0 and not up then return place ~= nil and (self.Reach or self.Near or self.Refusal ~= nil) end

	self.Root.Visible = ahead and point.Z > 0
	if not self.Root.Visible then return true end

	if usable or pressed then
		self.Open = approach(self.Open, 1, seconds.Open, dt)
	elseif ringed then
		self.Open = approach(self.Open, 0, seconds.Open, dt)
	end

	local shown = Motion.Smooth(self.Shown)
	local drift = (1 - shown) * Config.Drift * (if self.Taken then -1 else 1)
	local spot = Vector2.new(math.round(rest.X), math.round(rest.Y + drift * unit))

	self.Root.Position = UDim2.fromOffset(spot.X, spot.Y)

	progress(self, frame)

	local read = focus(self, frame, item, spot) or self.HeldAt ~= nil or pressed
	self.Focus = approach(self.Focus, if read and self.Open > 0 then 1 else 0, seconds.Focus, dt)
	self.Dim = approach(self.Dim, if self.Said then Config.Refused.Opacity else 1, seconds.Fade, dt)
	self.Press = approach(self.Press, if pressed then 1 else 0, seconds.Press, dt)

	local open = Motion.Smooth(self.Open)

	self.Key:Draw({
		Face = Face.Of(self.Prompt, frame.Input),
		Open = open,
		Press = Motion.Smooth(self.Press),
		Holds = self.Prompt.HoldDuration > 0 and not self.Said,
		Progress = self.Progress,
		Alpha = shown * self.Dim,
		Unit = unit,
	})
	self.Caption:Draw(phrase(self), shown * open * Motion.Smooth(self.Focus), unit)

	Touch.Fit(self.Button, frame.Input == (Enum :: any).PreferredInput.Touch and self.Reach, self.Caption.Across, unit)

	return true
end

return View
