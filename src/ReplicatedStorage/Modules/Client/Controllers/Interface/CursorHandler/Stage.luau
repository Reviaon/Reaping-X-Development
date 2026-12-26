--[[@
	**Stage**: draws the cursor: the mouse (`Head`) or the ring (`Scope`) in the middle, what the sights put round it, and the marks over it
	- **Mouse or ring:** the ring while the camera is locked or a weapon is being drawn, the mouse at any other time; one gives way to the other
	- **Sights** (`Sights/<Name>`, `Config.Sights.<Name>`) say how the ring stands. They are made the first time they are asked for, and pass it smoothly to one another
]]
local Players = game:GetService("Players")

local Config = require("./Config")
local Head = require("./Head")
local Marks = require("./Marks")
local Motion = require("./Motion")
local Scope = require("./Scope")
local Types = require("./Types")

local Stage = {}
Stage.__index = Stage

type Slot = {
	Sight: Types.Sight,
	Shown: number,
	View: Types.CursorView,
	Root: Frame,
}

local library = script.Parent:WaitForChild("Sights")

local function pivot(parent: Instance, name: string, order: number): Frame
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.BackgroundTransparency = 1
	frame.Size = UDim2.fromOffset(0, 0)
	frame.ZIndex = order
	frame.Parent = parent

	return frame
end

function Stage.new(): any
	local owner = Players.LocalPlayer
	local playerGui = owner and owner:FindFirstChildOfClass("PlayerGui")
	if not playerGui then return nil end

	local gui = Instance.new("ScreenGui")
	gui.Name = Config.Screen.Name
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	gui.DisplayOrder = Config.Screen.Order
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

	local root = pivot(gui, "Pointer", 1)
	local slots: { [string]: Slot } = {}

	local stage = setmetatable({
		Gui = gui,
		Root = root,
		Head = Head.new(pivot(root, "Mouse", 3)),
		Scope = Scope.new(pivot(root, "Ring", 2)),
		Aim = 0,
		Slots = slots,
		Marks = Marks.new(gui),
		Reveal = 1,
		Away = 0,
	}, Stage)

	gui.Parent = playerGui

	return stage
end

local function slotOf(self: any, name: string): Slot?
	local known: Slot? = self.Slots[name]
	if known then return known end

	local module = library:FindFirstChild(name)
	if not module or not module:IsA("ModuleScript") then return nil end

	local root = pivot(self.Root, name, 1)
	local maker = (require :: any)(module) :: Types.SightModule
	local slot: Slot = { Sight = maker.new(root, Config.Sights[name]), Shown = 0, View = { Sight = name }, Root = root }

	self.Slots[name] = slot
	return slot
end

function Stage.Unit(self: any): number
	local screen = Config.Screen
	return math.max(self.Gui.AbsoluteSize.Y / screen.Reference, screen.Least)
end

function Stage.Kick(self: any, name: string)
	local slot = slotOf(self, name)

	if slot and slot.Sight.Kick then
		slot.Sight:Kick()
	end
end

function Stage.Strike(self: any, kind: Types.MarkKind, point: Vector2?)
	self.Marks:Strike(kind, point)
end

function Stage.Bare(self: any): boolean
	return not self.Head.Ready and self.Aim < 0.5
end

local function pose(self: any, chosen: Slot?, frame: Types.StageFrame, seen: number): Types.Pose
	local tight = frame.Pressed or self.Marks:Showing()
	local radius, open, opacity, gap, weight = 0, 0, 0, 0, 0

	for _, slot: Slot in self.Slots do
		slot.Shown = Motion.Ease(slot.Shown, if slot == chosen then 1 else 0, Config.Swap, frame.Delta)

		local visible = slot.Shown > 0.01
		slot.Root.Visible = visible
		if not visible then continue end

		local share = slot.Shown
		local stands = slot.Sight:Step({
			View = slot.View,
			Shown = share * seen,
			Unit = frame.Unit,
			Delta = frame.Delta,
			Pressed = tight,
			Hovering = frame.Hovering,
		})

		radius += share * stands.Radius
		open += share * stands.Open
		opacity += share * stands.Opacity
		gap += share * (stands.Gap or 0)
		weight += share
	end

	if weight <= 0 then return { Radius = 0, Open = 0, Opacity = 0 } end

	return { Radius = radius / weight, Open = open / weight, Opacity = opacity / weight, Gap = gap / weight }
end

function Stage.Step(self: any, view: Types.CursorView, frame: Types.StageFrame)
	local dt, point = frame.Delta, frame.Point
	local chosen = slotOf(self, view.Sight)

	if chosen then
		chosen.View = view
	end

	self.Root.Position = UDim2.fromOffset(point.X, point.Y)
	self.Reveal = if frame.Jumped then 0 else math.min(self.Reveal + dt / Config.Reveal, 1)

	local aiming = frame.Locked or Config.Aiming[view.Phase or ""] == true
	local seen = if frame.Hidden then 0 else Motion.Out(self.Reveal)

	self.Aim = if frame.Jumped then (if aiming then 1 else 0) else Motion.Ease(self.Aim, if aiming then 1 else 0, Config.Swap, dt)
	self.Away = Motion.Ease(self.Away, if frame.Covering and not self.Marks:Showing() then 1 else 0, Config.Swap, dt)

	local stands = pose(self, chosen, frame, seen)
	stands.Radius *= Motion.Lerp(Config.Scope.Small, 1, self.Aim)

	self.Scope:Draw(stands, frame.Unit, stands.Opacity * seen * self.Aim * (1 - self.Away))
	self.Head:Draw({
		Shown = seen * (1 - self.Aim),
		Unit = frame.Unit,
		Delta = dt,
		Pressed = frame.Pressed,
		Hovering = frame.Hovering,
	})

	self.Marks:Step(dt, point, frame.Unit)
end

return Stage
