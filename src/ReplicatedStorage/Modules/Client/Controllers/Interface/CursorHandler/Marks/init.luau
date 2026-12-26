--[[@
	**Marks**: four worn slivers of the same metal as the mouse that flash on the cursor when a hit lands
	- **Kinds** (`Config.Marks.Kinds`): `Hit` is white, `Head` is red and held, `Kill` is red, longer and held longest
	- **A head shot** also writes one small word under the cursor, unless it killed
	- **One at a time:** a lesser mark never cuts off a greater one still held
]]
local Ink = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Interface/Ink")
local SoundService = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Effects/SoundService")

local Config = require("./Config")
local Motion = require("./Motion")
local Types = require("./Types")
local Word = require("@self/Word")

local Marks = {}
Marks.__index = Marks

local settings = Config.Marks

function Marks.new(parent: Instance): any
	local root = Instance.new("Frame")
	root.Name = "Marks"
	root.BackgroundTransparency = 1
	root.Size = UDim2.fromOffset(0, 0)
	root.ZIndex = 3
	root.Parent = parent

	local slivers = {}

	for index, angle in settings.Angles do
		slivers[index] = Ink.Picture(root, `Sliver{index}`, settings.Image)
		slivers[index].Label.Rotation = angle
	end

	task.spawn(Ink.Load, { settings.Image })

	return setmetatable({ Root = root, Slivers = slivers, Word = Word.new(root), Age = 0, LastAt = 0 }, Marks)
end

local function held(self: any, kind: Types.MarkKind): boolean
	local current: Types.MarkKind? = self.Kind
	if not current or settings.Rank[current] <= settings.Rank[kind] then return false end

	return self.Age < settings.Kinds[current].Hold
end

function Marks.Strike(self: any, kind: Types.MarkKind, point: Vector2?)
	local now = os.clock()
	local since = now - self.LastAt
	self.LastAt = now

	if kind ~= "Kill" or since > settings.KillWindow then
		self.Point = point
	end

	if kind == "Head" then
		self.Word:Show()
	elseif kind == "Kill" then
		self.Word:Hide()
	end

	SoundService:TryPlay(settings.Sounds[kind])

	if held(self, kind) then return end

	self.Kind = kind
	self.Age = 0
end

function Marks.Showing(self: any): boolean
	return self.Kind ~= nil and self.Point == nil
end

function Marks.Clear(self: any)
	self.Point = nil
end

function Marks.Step(self: any, dt: number, cursor: Vector2, unit: number)
	local point: Vector2 = self.Point or cursor
	self.Root.Position = UDim2.fromOffset(point.X, point.Y)
	self.Word:Step(dt, unit)

	local kind: Types.MarkKind? = self.Kind
	if not kind then return end

	local look = settings.Kinds[kind]
	self.Age += dt

	local scale = math.max(unit, settings.Least)
	local alpha = 1 - math.clamp((self.Age - look.Hold) / look.Fade, 0, 1)
	local middle = (look.From + look.Length / 2 + settings.Open * (1 - Motion.Out(self.Age / settings.Settle))) * scale

	local width = settings.Size.X * look.Length / settings.Long * scale
	local height = settings.Size.Y * settings.Thick * scale

	for index, sliver in self.Slivers do
		local radians = math.rad(settings.Angles[index])

		sliver.Label.Position = UDim2.fromOffset(math.cos(radians) * middle, math.sin(radians) * middle)
		Ink.SetPicture(sliver, width, height, look.Color, alpha)
	end

	if alpha <= 0 then
		self.Kind = nil
	end
end

return Marks
