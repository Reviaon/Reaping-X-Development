--[[@
	**Key**: the ring and the disc inside it, one shape from an empty ring to a key with its letter
	- **`Open`** goes 0 to 1 as the item comes into reach: the ring widens, and the disc fills it
	- **Held:** the ring is dim, and brightens round as `Progress` goes 0 to 1
	- **Worn:** once its images have loaded (`Wear`), the plain ring and disc give way to the scuffed ones as it opens
]]
local Ink = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Interface/Ink")

local Config = require("./Config")
local Motion = require("../CursorHandler/Motion")
local Types = require("./Types")

local Key = {}
Key.__index = Key

local look = Config.Key
local Bone = Ink.Palette.Bone
local ready = false

local function layer(parent: Instance, name: string, order: number): Frame
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.BackgroundTransparency = 1
	frame.Size = UDim2.fromOffset(0, 0)
	frame.ZIndex = order
	frame.Parent = parent

	return frame
end

function Key.Wear()
	ready = Ink.Load({ look.Worn.Key, look.Worn.Ring })
end

function Key.new(parent: Instance): any
	local under, over, top = layer(parent, "Ring", 1), layer(parent, "Disc", 2), layer(parent, "Face", 3)

	local letter = Ink.Text(top, "Letter", "", look.Letter.Look, 1)
	letter.Label.AnchorPoint = Vector2.new(0.5, 0.5)
	letter.Edge.Enabled = false

	return setmetatable({
		Ring = Ink.Arc(under, "Track"),
		Lit = Ink.Arc(layer(parent, "Lit", 2), "Lit"),
		Disc = Ink.Dot(over, "Disc"),
		WornRing = Ink.Picture(under, "WornTrack", look.Worn.Ring, look.Worn.RingPixels),
		WornLit = Ink.Picture(over, "WornLit", look.Worn.Ring, look.Worn.RingPixels),
		WornDisc = Ink.Picture(over, "WornDisc", look.Worn.Key, look.Worn.KeyPixels),
		Letter = letter,
		Icon = Ink.Picture(top, "Icon", ""),
	}, Key)
end

local function ring(self: any, state: Types.KeyState, extra: Vector2, worn: number)
	local near, reach = look.Near, look.Reach
	local open, unit = state.Open, state.Unit

	local radius = Motion.Lerp(near.Radius, reach.Radius - look.Press * state.Press, open)
	local thickness = Motion.Lerp(near.Thickness, if state.Holds then reach.Held else reach.Thickness, open) * unit
	local track = Motion.Lerp(1, if state.Holds then look.Track.Held else look.Track.Rest, open) * state.Alpha
	local size = (Vector2.one * radius * 2 + extra) * unit
	local span = 360 * state.Progress

	Ink.SetArc(self.Ring, radius * unit, 0, 360, thickness, Bone, track)
	self.Ring.Line.Transparency = 1 - track * (1 - worn)
	self.Ring.Edge.Transparency = 1 - state.Alpha * Motion.Lerp(0.6, 0.45, open)
	self.Ring.Frame.Size = UDim2.fromOffset(math.round(size.X), math.round(size.Y))

	Ink.SetArc(self.Lit, radius * unit, span / 2 - 90, span, thickness, Bone, state.Alpha * (1 - worn))
	self.Lit.Edge.Transparency = 1
	self.Lit.Frame.Size = self.Ring.Frame.Size

	local box = size + Vector2.one * (look.Worn.RingBox - reach.Radius * 2) * unit

	Ink.SetPicture(self.WornRing, box.X, box.Y, Bone, track * worn)
	Ink.SetPicture(self.WornLit, box.X, box.Y, Bone, state.Alpha * worn, -90, span)
end

local function disc(self: any, state: Types.KeyState, extra: Vector2, worn: number)
	local radius = Motion.Lerp(look.Near.Disc, look.Reach.Disc - look.Press * state.Press, state.Open) * state.Unit
	local alpha = state.Alpha * state.Open
	local size = Vector2.one * radius * 2 + extra * state.Unit

	Ink.SetDot(self.Disc, radius * 2, Bone, alpha)
	self.Disc.Frame.Size = UDim2.fromOffset(math.round(size.X), math.round(size.Y))
	self.Disc.Frame.BackgroundTransparency = 1 - alpha * (1 - worn)
	self.Disc.Edge.Transparency = 1 - alpha * look.Edge.Opacity

	local box = size + Vector2.one * (look.Worn.KeyBox - look.Reach.Disc * 2) * state.Unit

	Ink.SetPicture(self.WornDisc, box.X, box.Y, Bone, alpha * worn)
end

local function face(self: any, state: Types.KeyState)
	local shown = state.Face
	local text = shown.Text or ""
	local alpha = state.Alpha * math.max(state.Open * 2 - 1, 0)
	local size = if #text > 1 then look.Word else look.Letter.Look.Size

	self.Letter.Label.Text = text
	self.Letter.Label.TextSize = (size - look.Letter.Press * state.Press) * state.Unit
	Ink.SetText(self.Letter, 0, UDim.new(0, math.round(-look.Letter.Lift * state.Unit)), if text == "" then 0 else alpha)

	self.Icon.Label.Image = shown.Image or ""
	Ink.SetPicture(self.Icon, look.Icon * state.Unit, look.Icon * state.Unit, look.Ink, if shown.Image then alpha else 0)
end

function Key.Draw(self: any, state: Types.KeyState)
	local full = look.Reach.Disc * 2
	local wide = state.Face.Wide
	local extra = if wide then Vector2.new(wide - full, look.Tall - full) * state.Open else Vector2.zero

	ring(self, state, extra, if ready then state.Open else 0)
	disc(self, state, extra, if ready then 1 else 0)
	face(self, state)
end

return Key
