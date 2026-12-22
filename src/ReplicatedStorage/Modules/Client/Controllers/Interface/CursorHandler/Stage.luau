--[[@
	**Stage**: draws the cursor: the dot in the middle, the sights round it, and the marks over it
	- **The dot** is always there, and takes its size from whichever sight shows
	- **Sights** (`Sights/<Name>`, `Config.Sights.<Name>`) are made the first time they are asked for, and fade into one another
]]
local Players = game:GetService("Players")

local Ink = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Interface/Ink")

local Config = require("./Config")
local Marks = require("./Marks")
local Motion = require("./Motion")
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
		Core = Ink.Dot(pivot(root, "Middle", 2), "Dot"),
		Slots = slots,
		Marks = Marks.new(gui),
		Reveal = 1,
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

function Stage.Step(self: any, dt: number, view: Types.CursorView, point: Vector2, jumped: boolean, hidden: boolean, pressed: boolean, hovering: boolean)
	local unit = self:Unit()
	local shown = slotOf(self, view.Sight)

	if shown then
		shown.View = view
	end

	self.Root.Position = UDim2.fromOffset(point.X, point.Y)
	self.Reveal = if jumped then 0 else math.min(self.Reveal + dt / Config.Reveal, 1)

	local seen = if hidden then 0 else Motion.Out(self.Reveal)
	local across, weight = 0, 0

	for _, slot: Slot in self.Slots do
		slot.Shown = Motion.Ease(slot.Shown, if slot == shown then 1 else 0, Config.Swap, dt)

		local visible = slot.Shown > 0.01
		slot.Root.Visible = visible
		if not visible then continue end

		across += slot.Shown * slot.Sight:Step({
			View = slot.View,
			Shown = slot.Shown * seen,
			Unit = unit,
			Delta = dt,
			Pressed = pressed,
			Hovering = hovering,
		})
		weight += slot.Shown
	end

	if weight > 0 then
		Ink.SetDot(self.Core, across / weight * unit, Ink.Palette.Bone, seen)
	end

	self.Marks:Step(dt, point, unit)
end

return Stage
