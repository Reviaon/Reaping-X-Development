local CursorConfig = require("../CursorHandler/Config")
local Ink = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Interface/Ink")

local Types = require("./Types")

local Font = "rbxasset://fonts/families/TitilliumWeb.json"

--@ Sizes are pixels on a 1080-high screen
local Config: Types.Config = {
	Screen = {
		Name = "Prompts",
		Order = 5, --@ Under every other interface
		Reference = 1080,
		Least = 0.85, --@ Smallest share of those sizes, however small the screen
	},
	Step = "Prompts", --@ Render step name
	Priority = CursorConfig.Priority - 1, --@ After the camera, before the cursor it closes in
	Most = 4, --@ Empty rings shown at once, on the nearest
	Lift = 42, --@ How far over the item it sits, so it never covers it
	Clear = Vector2.new(60, 46), --@ An empty ring this near an open key, across and down, makes way for it
	Seconds = { Fade = 0.14, Open = 0.16, Focus = 0.11, Press = 0.105, Unwind = 0.14 },
	Drift = 3, --@ It settles down into place this far, and lifts away when used
	Focus = { --@ How near the mouse has to be to the item or its key
		Read = 120, --@ For its words to show; always, on gamepad and touch
		Over = 34, --@ For the cursor to close in on it
		Key = 20, --@ From the middle of its key, for the cursor to get out of the letter's way
	},
	Sight = { Every = 0.15, Slack = 2 }, --@ An empty ring is hidden behind walls: seconds between looks, and studs short of the item a wall must be
	Refused = { Every = 0.15, Opacity = 0.32 }, --@ One this player can't use, with a reason: seconds between looks for the nearest, and how dim its key is
	Touch = 44, --@ Smallest side of what a finger can press
	Key = {
		Near = { Radius = 8.1, Thickness = 1.8, Disc = 5.1 },
		Reach = { Radius = 17, Thickness = 1.4, Held = 1.6, Disc = 14 }, --@ `Held` is the ring's thickness on a key that is held
		Press = 2, --@ Taken off both radiuses while pressed
		Track = { Rest = 0.92, Held = 0.27 }, --@ Opacity of the ring; dim on a key that is held, and brightened round as it is
		Edge = { Width = 1, Opacity = 0.35 }, --@ Dark edge round the disc
		Ink = Color3.fromRGB(9, 11, 10),
		Letter = { Look = { Weight = Enum.FontWeight.Bold, Size = 36, Color = Color3.fromRGB(9, 11, 10), Font = Font }, Lift = 0.6, Press = 3 },
		Word = 23, --@ Text size of a longer name on the key ("Tap", "Shift")
		Icon = 20, --@ A console button with no letter
		Tall = 26, --@ Height of a key wide enough for a word
		Worn = { --@ White images of the scuffed disc and ring, tinted; plain ones are drawn until they have loaded
			Key = "rbxassetid://82222212385959",
			Ring = "rbxassetid://97786172730189",
			KeyBox = 28.5, --@ Pixels each image's square stands for at full size
			RingBox = 36,
			KeyPixels = 112, --@ Pixels across each image itself
			RingPixels = 144,
		},
	},
	Caption = {
		Look = { Weight = Enum.FontWeight.SemiBold, Size = 27, Color = Ink.Palette.Bone, Font = Font, Edge = { Width = 1.5, Opacity = 0.6 } },
		Count = Ink.Palette.Blood,
		Drop = 27, --@ From the middle of the key to the middle of the words
		Gap = 6,
		Hold = "Hold to", --@ Before the action of a prompt that is held
	},
	Names = { --@ Keys whose own name is too long for one
		LeftShift = "Shift",
		RightShift = "Shift",
		LeftControl = "Ctrl",
		RightControl = "Ctrl",
		LeftAlt = "Alt",
		RightAlt = "Alt",
		Return = "Enter",
		Space = "Space",
	},
	Pad = { ButtonA = "A", ButtonB = "B", ButtonX = "X", ButtonY = "Y", ButtonL1 = "LB", ButtonR1 = "RB", ButtonL2 = "LT", ButtonR2 = "RT" },
	Taps = { --@ On touch
		Tap = { Text = "Tap", Wide = 36 },
		Hold = { Text = "Hold", Wide = 43 },
	},
}

return Config
