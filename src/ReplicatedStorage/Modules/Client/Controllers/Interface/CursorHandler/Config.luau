local Ink = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Interface/Ink")

local Types = require("./Types")

local Palette = Ink.Palette
local Core = 4 --@ The dot in the middle, the same in every sight

--@ Sizes are pixels on a 1080-high screen
local Dot: Types.DotLook = {
	Core = Core,
	Rate = 26,
	Ring = { From = 5, Radius = 9, Pressed = 7, Thickness = 1.5, Opacity = 0.85 }, --@ Only over a button on screen
}

local Limbs: Types.LimbsLook = { --@ Shared by every drawn weapon, so one rule reads them all: closed in means ready
	Core = Core,
	Out = { Rest = 18, Drawn = 13, Loosed = 20 }, --@ How far out they stand: at rest, ready, and thrown to as the shot goes
	Span = { Rest = 54, Drawn = 86, Bare = 20 }, --@ Degrees each covers: at rest, ready, and with nothing to shoot (it grows back as the next shot is loaded)
	Thickness = 2,
	Opacity = { Rest = 0.85, Drawn = 1, Bare = 0.75 },
	Follow = 22, --@ How quickly it all moves to where it should be
}

local Bow: Types.BowLook = {
	Limbs = Limbs,
	Steady = 0.86, --@ Share of the limbs' distance while crouched
	Count = { --@ Arrows left, beside the sight
		Look = { Weight = Enum.FontWeight.Medium, Size = 15, Color = Palette.Bone },
		Icon = { --@ An arrow, pointing up to the right
			Turn = -45,
			Thickness = 1,
			Edge = 0.5,
			Strokes = { --@ Along and across the arrow from its middle, length, and turn from its line
				{ 0, 0, 14, 0 }, --@ Shaft
				{ 5, -2, 5, 45 }, --@ Head
				{ 5, 2, 5, -45 },
				{ -7, -1.5, 4, 45 }, --@ Feathers
				{ -7, 1.5, 4, -45 },
				{ -4, -1.5, 4, 45 },
				{ -4, 1.5, 4, -45 },
			},
		},
		X = 32, --@ Middle of the arrow
		Y = 14,
		Gap = 11, --@ From there to the number
		Low = 2, --@ At this many or fewer it stays up
		Hold = 1.4, --@ Otherwise it shows this long after the count changes
		Fade = 0.35,
	},
}

local Throw: Types.ThrowLook = {
	Limbs = Limbs,
	Steady = 1,
}

local Marks: Types.MarksConfig = { --@ Four strokes on the diagonals
	Angles = { 45, 135, 225, 315 },
	Thickness = 1,
	Edge = 0.5, --@ Dark edge on each side; a full pixel makes so thin a stroke look heavy
	Open = 4, --@ They land this much further out and close in over `Settle` seconds
	Settle = 0.06,
	Kinds = { --@ `From` the middle to where each stroke starts
		Hit = { Color = Palette.Bone, From = 6, Length = 7, Hold = 0.09, Fade = 0.14 },
		Head = { Color = Palette.Blood, From = 6, Length = 9, Hold = 0.32, Fade = 0.24 },
		Kill = { Color = Palette.Blood, From = 5, Length = 11, Hold = 0.55, Fade = 0.35 },
	},
	Rank = { Hit = 1, Head = 2, Kill = 3 }, --@ A lesser mark never cuts off a greater one that is still held
	KillWindow = 0.6, --@ Seconds after a mark that a kill is struck at the same spot
	Word = { --@ Quiet, under the cursor on a head shot: the red mark says it first, and the kill line takes its place
		Text = "Headshot",
		Look = { Weight = Enum.FontWeight.Regular, Size = 13, Color = Palette.Bone },
		Opacity = 0.8,
		Drop = 30,
		In = 0.12,
		Hold = 0.4,
		Fade = 0.35,
	},
	Sounds = { --@ Played if a Sound of that path is in `Storage.Sounds` (or the SoundLibrary); silent until then
		Head = "Interface.Headshot",
		Kill = "Interface.Kill",
	},
}

local Config: Types.CursorConfig = {
	Rest = "Dot", --@ Sight shown whenever nothing presents one
	Step = "Cursor", --@ Render step name
	Priority = Enum.RenderPriority.Camera.Value + 4, --@ After the camera and every weapon that presents a sight
	Screen = {
		Name = "Cursor",
		Order = 10000, --@ Over every other interface; the Konsole is 8241
		Reference = 1080, --@ Screen height the sizes are written for
		Least = 0.85, --@ Smallest share of those sizes, however small the screen
	},
	Reveal = 0.12, --@ Seconds it fades in after the camera locks or unlocks and it jumps to a new spot
	RevealJump = 24, --@ Pixels it must jump
	RevealWindow = 0.15, --@ Seconds after the camera locks or unlocks that such a jump counts
	Swap = 18, --@ How quickly one sight gives way to another
	HoverEvery = 0.08, --@ Seconds between looks for a button under the mouse
	ConfirmWindow = 1.5, --@ Seconds a reported projectile hit keeps its aim point waiting for the server's hit
	Sights = { --@ Each is a `Sights` child by name
		Dot = Dot,
		Bow = Bow,
		Throw = Throw,
	},
	Marks = Marks,
}

return Config
