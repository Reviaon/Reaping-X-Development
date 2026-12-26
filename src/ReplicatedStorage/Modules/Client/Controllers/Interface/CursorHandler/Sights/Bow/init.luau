--[[@
	**Bow**: a dot in a cup with a line to each side, built by the pull of the string itself
	- **As the string is pulled** the shift lock's ring shrinks to a cup round a dot, and the `Rail` grows out of it; the cup closes at full draw
	- **Let go** and it all flies apart and is gone; cancel, and the pull runs back
	- **Arrows left** (`Count`) are an arrow and a number beside it
]]
local Count = require("@self/Count")
local Rail = require("@self/Rail")
local Motion = require("../Motion")
local Pull = require("../Pull")
local Types = require("../Types")

local Bow = {}
Bow.__index = Bow

function Bow.new(parent: Instance, look: Types.BowLook): Types.Sight
	return setmetatable({
		Look = look,
		Count = Count.new(parent, look.Count),
		Rail = Rail.new(parent, look.Rail),
		Pose = table.clone(look.Rest),
		Pull = 0,
		Kicked = 1,
		Loosed = false,
	}, Bow) :: any
end

function Bow.Kick(self: any)
	self.Loosed = true
	self.Pull = 1
	self.Kicked = 0
end

local function pull(self: any, view: Types.CursorView, dt: number)
	local look: Types.BowLook = self.Look

	if view.Phase ~= "Firing" then
		self.Loosed = false
	end

	local drawn = Pull.Of(view, self.Loosed)

	if drawn then
		self.Kicked = 1
		self.Pull = Motion.Ease(self.Pull, drawn, look.Track, dt)
	elseif self.Kicked < 1 then
		self.Kicked = math.min(self.Kicked + dt / look.Kick, 1)
		self.Pull = if self.Kicked < 1 then 1 else 0
	else
		self.Pull = Motion.Ease(self.Pull, 0, look.Back, dt)
	end
end

local function stands(self: any, view: Types.CursorView): Types.Pose
	local look: Types.BowLook = self.Look
	local pose = Motion.Between(look.Rest, look.Cup, Motion.Smooth(Motion.Span(self.Pull, look.CupIn)))

	pose = Motion.Between(pose, look.Ready, Motion.Smooth(Motion.Span(self.Pull, look.Rail.ReadyIn)))

	if self.Kicked < 1 then
		pose = Motion.Between(pose, look.Loosed, Motion.Out(self.Kicked))
	end

	pose.Radius *= if view.Steady then look.Steady else 1
	pose.Opacity *= Motion.Lerp(look.Bare, 1, Pull.Loaded(view))

	return pose
end

function Bow.Step(self: any, frame: Types.SightFrame): Types.Pose
	local look: Types.BowLook = self.Look
	local view = frame.View

	pull(self, view, frame.Delta)

	self.Pose = Motion.Follow(self.Pose, stands(self, view), look.Follow, frame.Delta)

	local pushed = if self.Kicked < 1 then Motion.Out(self.Kicked) else 0

	self.Rail:Draw({
		Pull = self.Pull,
		Push = pushed,
		Radius = self.Pose.Radius,
		Unit = frame.Unit,
		Delta = frame.Delta,
		Alpha = frame.Shown * (1 - pushed),
	}, view.Drops)

	self.Count:Step(frame)

	return self.Pose
end

return Bow
