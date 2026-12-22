local Ink = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Interface/Ink")
local InkTypes = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Interface/Ink/Types")

local Config = require("../Config")

local Word = {}
Word.__index = Word

local look = Config.Marks.Word

function Word.new(parent: Instance): any
	return setmetatable({ Parent = parent, Age = math.huge, Unit = 0 }, Word)
end

function Word.Show(self: any)
	self.Age = 0
end

function Word.Hide(self: any)
	self.Age = math.huge

	if self.Text then
		Ink.SetText(self.Text, 0, UDim.new(), 0)
	end
end

local function textFor(self: any, unit: number): InkTypes.Text
	if self.Text and self.Unit == unit then return self.Text end

	if self.Text then
		self.Text.Label:Destroy()
	end

	self.Unit = unit
	self.Text = Ink.Text(self.Parent, "Word", look.Text, look.Look, unit)

	return self.Text
end

function Word.Step(self: any, dt: number, unit: number)
	if self.Age == math.huge then return end

	local text = textFor(self, unit)
	self.Age += dt

	local arrive = math.clamp(self.Age / look.In, 0, 1)
	local leave = math.clamp((self.Age - look.Hold) / look.Fade, 0, 1)

	Ink.SetText(text, -math.round(text.Label.AbsoluteSize.X / 2), UDim.new(0, math.round(look.Drop * unit)), look.Opacity * arrive * (1 - leave))

	if leave >= 1 then
		self.Age = math.huge
	end
end

return Word
