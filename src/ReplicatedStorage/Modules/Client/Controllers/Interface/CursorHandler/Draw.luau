--[[@
	**Draw**: how the ring stands for a drawn weapon, followed from the weapon's real phase
	- **At rest** it is the shift lock's own ring; as a draw starts the top opens, then closes with the draw's own progress
	- **Whole and tight** means the shot is ready; the last of it closes only at full draw (`Snap`)
	- **Dim** with nothing to shoot, and brightens as the next shot is made ready
	- **`Kick`** throws it open as the shot goes
]]
local Motion = require("./Motion")
local Pull = require("./Pull")
local Types = require("./Types")

local Draw = {}
Draw.__index = Draw

function Draw.new(look: Types.DrawLook, steady: number): any
	return setmetatable({ Look = look, Steady = steady, Pose = table.clone(look.Rest), Loosed = false }, Draw)
end

function Draw.Kick(self: any)
	self.Loosed = true
	self.Pose = table.clone(self.Look.Loosed)
end

local function drawnOf(self: any, view: Types.CursorView): number?
	local snap = self.Look.Snap
	local pulled = Pull.Of(view, self.Loosed)
	if not pulled then return nil end

	return (1 - snap.Share) * pulled + snap.Share * Motion.Smooth((pulled - snap.From) / (1 - snap.From))
end

function Draw.Step(self: any, frame: Types.SightFrame): Types.Pose
	local look: Types.DrawLook = self.Look
	local view = frame.View

	if view.Phase ~= "Firing" then
		self.Loosed = false
	end

	local drawn = drawnOf(self, view)
	local target = if drawn then Motion.Between(look.Aim, look.Ready, drawn) else look.Rest

	self.Pose = Motion.Follow(self.Pose, {
		Radius = target.Radius * (if view.Steady then self.Steady else 1),
		Open = target.Open,
		Opacity = target.Opacity * Motion.Lerp(look.Bare, 1, Pull.Loaded(view)),
	}, look.Follow, frame.Delta)

	return self.Pose
end

return Draw
