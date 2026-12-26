--[[@
	**Caption**: the words under a prompt's key, with a red count after them when it can't be used
]]
local Ink = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Interface/Ink")

local Config = require("./Config")
local Types = require("./Types")

local Caption = {}
Caption.__index = Caption

local look = Config.Caption

function Caption.new(parent: Instance): any
	return setmetatable({ Words = Ink.Text(parent, "Words", "", look.Look, 1), Count = Ink.Text(parent, "Count", "", look.Look, 1) }, Caption)
end

function Caption.Draw(self: any, phrase: Types.Phrase, alpha: number, unit: number)
	local words, count = self.Words, self.Count
	local size = look.Look.Size * unit

	words.Label.Text = phrase.Text
	words.Label.TextSize = size
	count.Label.Text = phrase.Count or ""
	count.Label.TextSize = size
	count.Label.TextColor3 = look.Count

	local across = words.Label.TextBounds.X
	local total = across + if phrase.Count then look.Gap * unit + count.Label.TextBounds.X else 0
	local left = math.round(-total / 2)
	local y = UDim.new(0, math.round(look.Drop * unit))

	Ink.SetText(words, left, y, if phrase.Text == "" then 0 else alpha)
	Ink.SetText(count, left + across + math.round(look.Gap * unit), y, if phrase.Count then alpha else 0)
	self.Across = total
end

return Caption
