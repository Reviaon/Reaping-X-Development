local Ink = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Interface/Ink")

local Types = require("./Types")

local Palette = Ink.Palette

--@ Sizes are pixels on a 1080-high screen
local Head: Types.HeadLook = { --@ The mouse while the camera is free
	Image = "rbxassetid://90826661259319",
	Size = Vector2.new(20, 26), --@ The whole image; the head itself is about 14 by 21
	Tip = Vector2.new(2, 2), --@ Where its point is in the image
	Over = 1.2, --@ On a button, or an item in reach
	Pressed = 0.89,
	Least = 1, --@ It never gets smaller than its real size, however small the screen; any less blurs its thin edges
	Small = 0.5, --@ Share of its size it goes down to as it gives way to the ring
	Rate = 26,
}

local Scope: Types.ScopeLook = { --@ The ring of the shift lock and of every aim
	Thickness = 1.5,
	Shade = { --@ Its soft shadow, widest first
		{ Width = 5, Opacity = 0.13 },
		{ Width = 3.7, Opacity = 0.22 },
		{ Width = 2.6, Opacity = 0.34 },
	},
	Whole = 2.25, --@ Height the ring is solid up to, in radii from its middle: whole, and half open
	Half = 0.5,
	Fade = 1.15, --@ Radii it takes to wear away below that height
	Wear = { 1, 0.7, 0.5, 0.85, 0.55, 0.9, 0.7, 1, 0.92, 1, 1, 0.88, 1, 0.8, 1, 0.6, 0.9, 0.5, 0.75, 1 }, --@ Brightness left at even steps clockwise from the top; 20 is the most a gradient holds
	Small = 0.4,
	Notice = 0.004, --@ Smallest change of `Open` worth redrawing for
	GapFade = 26, --@ Degrees over which the bottom's gap wears away
	GapNotice = 0.5, --@ Smallest change of `Gap`, in degrees, worth redrawing for
	Hidden = 0.01,
}

local Sliver: Types.SliverLook = { --@ Every short straight line round a sight
	Wear = { 1, 0.92, 1, 0.74 }, --@ Brightness left at even steps from where it starts
	Shade = { --@ Its soft shadow
		{ Width = 1, Opacity = 0.34 },
		{ Width = 2, Opacity = 0.16 },
	},
	Hidden = 0.01,
}

local Rest: Types.Pose = { Radius = 8, Open = 0.65, Opacity = 1 } --@ The shift lock; a weapon's aim starts from it and goes back to it

local Drawn: Types.DrawLook = { --@ Shared by every thrown weapon, so one rule reads them all: a whole ring means shoot
	Rest = Rest,
	Aim = { Radius = 10.5, Open = 1, Opacity = 1 }, --@ As the draw starts
	Ready = { Radius = 6, Open = 0, Opacity = 1 },
	Loosed = { Radius = 13, Open = 1.15, Opacity = 1 }, --@ Thrown open as the shot goes
	Bare = 0.42, --@ Opacity with nothing to shoot
	Snap = { From = 0.88, Share = 0.23 }, --@ The last of the closing, kept for the end of the draw
	Follow = 22, --@ How quickly it moves to where it should be
}

local Lock: Types.LockLook = {
	Rest = Rest,
	Over = { Radius = 7, Open = 0.35, Opacity = 1 }, --@ On an item in reach
	Pressed = { Radius = 7, Open = 0.65, Opacity = 1 },
	Rate = 26,
}

local Bow: Types.BowLook = { --@ Every `In` is the share of the string's pull a part arrives over
	Rest = Rest,
	Cup = { Radius = 5.4, Open = 1.12, Opacity = 1, Gap = 62 }, --@ What the ring shrinks to as the draw starts
	Ready = { Radius = 5.4, Open = 1.12, Opacity = 1, Gap = 0 }, --@ Full draw
	Loosed = { Radius = 11, Open = 1.12, Opacity = 0, Gap = 0 },
	CupIn = { From = 0, Lasts = 0.24 },
	Bare = 0.42, --@ Opacity with nothing to shoot
	Steady = 0.85, --@ Share of the cup's size while crouched; the drop marks are real distances and never change with it
	Kick = 0.15, --@ Seconds it takes to fly apart as the arrow goes
	Track = 40, --@ How quickly it follows the string
	Back = 16, --@ How quickly it runs back when the draw is cancelled
	Follow = 30, --@ How quickly the ring moves to where it should be
	Rail = {
		Thickness = 1.5,
		Dim = 0.82, --@ Share of its brightness until full draw
		Dot = 4,
		Arm = 10, --@ Length of each
		ArmGap = 0.8, --@ From the cup's edge
		ArmLift = 1.5, --@ Above the dot's middle
		Marks = { --@ One for each of the weapon's `drop_marks`, if it has any, nearest first; the shape says which distance it is. An upright one counts from its top
			{ Width = 11, Height = 0 },
			{ Width = 7, Height = 0 },
			{ Width = 0, Height = 8 },
		},
		Small = 0.25, --@ Share of its width a mark sets off with
		Clear = 7.5, --@ A mark closer under the dot than this would touch the cup and is left out
		ClearFade = 2,
		Fall = 7, --@ How far the marks drop as the arrow goes
		Follow = 26, --@ How quickly they move as the view turns
		DotIn = { From = 0.04, Lasts = 0.2 },
		ArmsIn = { From = 0.1, Lasts = 0.76 }, --@ Nearly the whole pull, so they show how far it has come
		MarksFrom = 0.28, --@ Share of the pull the first mark sets off at, how much later each next one does, and how long each takes
		MarksEvery = 0.21,
		MarksLast = 0.2,
		ReadyIn = { From = 0.88, Lasts = 0.12 },
	},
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
		X = 28, --@ Middle of the arrow
		Y = 14,
		Gap = 11, --@ From there to the number
		Low = 2, --@ At this many or fewer it stays up
		Hold = 1.4, --@ Otherwise it shows this long after the count changes
		Fade = 0.35,
	},
}

local Throw: Types.ThrowLook = {
	Draw = Drawn,
	Steady = 1,
}

local Marks: Types.MarksConfig = { --@ Four worn slivers on the diagonals, their points toward the middle
	Angles = { 45, 135, 225, 315 },
	Image = "rbxassetid://105433751620338",
	Size = Vector2.new(16, 6), --@ The whole image; the sliver in it is `Long` from end to end
	Long = 12,
	Thick = 1.4, --@ Share of the image's own thickness, whatever the length
	Least = 1, --@ As the mouse: never under real size, where they fade into the ground
	Open = 4, --@ They land this much further out and close in over `Settle` seconds
	Settle = 0.06,
	Kinds = { --@ `From` the middle to where each stroke starts
		Hit = { Color = Palette.White, From = 10, Length = 11, Hold = 0.09, Fade = 0.14 },
		Head = { Color = Palette.Blood, From = 10, Length = 13, Hold = 0.32, Fade = 0.24 },
		Kill = { Color = Palette.Blood, From = 9, Length = 16, Hold = 0.55, Fade = 0.35 },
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
	Rest = "Lock", --@ Sight shown whenever nothing presents one
	Step = "Cursor", --@ Render step name
	Head = Head,
	Scope = Scope,
	Sliver = Sliver,
	Aiming = { Drawing = true, Holding = true, Firing = true }, --@ Phases that show the ring even while the camera is free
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
		Lock = Lock,
		Bow = Bow,
		Throw = Throw,
	},
	Marks = Marks,
}

return Config
