--[[@
	**Draw**: where a drawn weapon's sight stands, followed from the weapon's real phase
	- **Drawn** goes 0 to 1 with the draw's own progress
	- **Loaded** goes 0 to 1 as the next shot is put on the string
	- **Out** is how far from the dot its strokes stand; `Kick` throws them out as the shot goes, and they come back
]]
local Motion = require("./Motion")
local Types = require("./Types")

local Draw = {}
Draw.__index = Draw

function Draw.new(look: Types.DrawLook, steady: number): any
	return setmetatable({
		Look = look,
		Steady = steady,
		Out = look.Out.Rest,
		Opacity = 0,
		Drawn = 0,
		Loaded = 1,
		Loosed = false,
	}, Draw)
end

function Draw.Kick(self: any)
	self.Loosed = true
	self.Out = self.Look.Out.Loosed
end

local function drawnOf(self: any, view: Types.CursorView): number
	if view.Phase == "Drawing" then return Motion.Smooth(view.Progress or 0) end
	if view.Phase == "Holding" then return 1 end

	return if view.Phase == "Firing" and not self.Loosed then 1 else 0
end

local function loadedOf(view: Types.CursorView): number
	if view.Phase == "Reloading" then return math.clamp(view.Progress or 0, 0, 1) end

	return if view.Nocked == false and view.Phase == "Idle" then 0 else 1
end

function Draw.Step(self: any, frame: Types.SightFrame)
	local look: Types.DrawLook = self.Look
	local view = frame.View
	local dt = frame.Delta

	if view.Phase ~= "Firing" then
		self.Loosed = false
	end

	local drawn = drawnOf(self, view)
	local steady = if view.Steady then self.Steady else 1

	self.Loaded = loadedOf(view)
	self.Drawn = Motion.Ease(self.Drawn, drawn, look.Follow, dt)
	self.Out = Motion.Ease(self.Out, Motion.Lerp(look.Out.Rest, look.Out.Drawn, drawn) * steady, look.Follow, dt)
	self.Opacity = Motion.Ease(self.Opacity, Motion.Lerp(Motion.Lerp(look.Opacity.Bare, look.Opacity.Rest, self.Loaded), look.Opacity.Drawn, drawn), look.Follow, dt)
end

return Draw
