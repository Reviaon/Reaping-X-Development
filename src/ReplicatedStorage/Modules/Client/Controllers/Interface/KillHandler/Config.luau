local Ink = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Interface/Ink")

local Types = require("./Types")

local Palette = Ink.Palette

--@ Sizes are pixels on a 1080-high screen
local Config: Types.Config = {
	Screen = {
		Name = "Kills",
		Order = 9999, --@ Just under the cursor
		Reference = 1080,
		Least = 0.78, --@ Smallest share of those sizes, however small the screen
	},
	Step = "Kills", --@ Render step name
	After = 1, --@ Render priority past the cursor's own, so the line never trails the mouse
	Drop = 42, --@ How far under the mouse the newest kill hangs; over it instead when there is no room below
	Margin = 14, --@ Kept clear of the screen's sides
	Alone = 0.635, --@ With no mouse (touch) it sits in the middle, this far down the screen
	Most = 3, --@ Kills shown at once
	Text = "KILLED",
	Longest = 24, --@ Characters shown of a very long name
	Size = 19,
	Gap = 9, --@ Between the word and the name
	Looks = {
		Word = { Weight = Enum.FontWeight.Bold, Size = 19, Color = Palette.Blood },
		Name = { Weight = Enum.FontWeight.Medium, Size = 19, Color = Palette.Bone },
	},
	Wipe = { Color = Palette.Blood, Height = 17, Opacity = 0.9, Lead = 0.16, Trail = 0.36 }, --@ A red block runs across and the words are left behind it: seconds its front and its back take to cross
	Line = { Color = Color3.fromRGB(255, 255, 255), Drop = 12, Thickness = 1, Opacity = 0.8, Past = 46, Lead = 0.3, Trail = 0.55 }, --@ Hairline under it that runs on past the name and is gone
	Hold = 2.4, --@ Seconds it stays
	Fade = 0.35,
	Stack = { Step = 25, Dim = 0.5, Rate = 16 }, --@ An older kill moves a line further from the mouse and dims
}

return Config
