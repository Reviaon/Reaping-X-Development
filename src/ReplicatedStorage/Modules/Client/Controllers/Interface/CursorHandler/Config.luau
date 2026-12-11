local Types = require("./Types")

local Config: Types.CursorConfig = {
	Rest = "dot", --@ Sheet shown whenever nothing presents a sight: the everyday cursor
	RestScale = 1.3, --@ Size of the dot and its hit marker together, as a share of a weapon's sight frame
	RestFlash = 0.5, --@ Hit-marker size on the dot relative to the dot (before RestScale); its ticks are spread for the bow's wider reticle
	TemplatePath = { "Storage", "UIFolder", "RangedCursorUI" }, --@ Under ReplicatedStorage; size, layering and opacity are tuned on the template
	Sight = "Sight", --@ Frame in the template whose ImageLabels all show a weapon's sheet (more labels = more opaque)
	Contact = "Contact", --@ Frame whose ImageLabels show hit markers
	Cell = 128, --@ Pixels per frame in every sheet
	Step = "Cursor", --@ Render step name
	Priority = Enum.RenderPriority.Camera.Value + 4, --@ After the camera and every weapon that presents a sight
	Reveal = 0.12, --@ Seconds the sight fades in when it appears or moves to a new spot (the camera locking to aim)
	RevealJump = 24, --@ Pixels the sight must jump when the camera locks or unlocks before it fades in at the new spot
	RevealWindow = 0.15, --@ Seconds after the camera locks or unlocks that such a jump counts
	ConfirmWindow = 1.5, --@ Seconds a reported projectile hit keeps its aim point waiting for the server's hit
	Target = "target_hit_overlay", --@ Sheet for a hit the local player landed on someone
	Surface = "surface_hit_overlay", --@ Sheet for an own shot hitting the world
	SurfaceFlash = false, --@ Mark world hits too; most games mark body hits only
	Headshot = { --@ A head shot's marker tints this, then eases back to its own colour
		Color = Color3.fromRGB(255, 45, 45),
		Hold = 0.12, --@ Seconds it stays fully tinted
		Fade = 0.25, --@ Seconds it takes to ease back
	},

	Images = { --@ Sheet -> uploaded image id; sights stay off until every required one is set
		dot = "rbxassetid://108889544818492", --@ Cursor_Dot's image (its decal is 86134953702831): the reticle's own aim dot in the same 128 px cell, so it shows at the same size
		idle_ready = "rbxassetid://128634016657910",
		idle_unnocked = "rbxassetid://130393825470038",
		idle_throw = "rbxassetid://103872503392803",
		drawing = "rbxassetid://107730479843064",
		full_draw = "rbxassetid://89158456812767",
		released = "rbxassetid://95210693835019",
		reloading = "rbxassetid://134388215192800",
		empty_quiver = "rbxassetid://118465286897446",
		target_hit_overlay = "rbxassetid://108829297127042",
		surface_hit_overlay = "rbxassetid://93321969415457",
	},

	Optional = { --@ Sheets the cursor runs without
		surface_hit_overlay = true,
	},

	Sheets = { --@ Frame layout and playback per sheet; Progress sheets follow the presenter's progress instead of a clock
		dot = { Count = 1, Columns = 1, Loop = true },
		idle_ready = { Count = 24, Columns = 6, Fps = 12, Loop = true },
		idle_unnocked = { Count = 24, Columns = 6, Fps = 12, Loop = true },
		idle_throw = { Count = 24, Columns = 6, Fps = 12, Loop = true },
		drawing = { Count = 33, Columns = 8, Progress = true },
		full_draw = { Count = 32, Columns = 8, Fps = 16, Loop = true },
		released = { Count = 8, Columns = 4, Fps = 32 },
		reloading = { Count = 16, Columns = 4, Progress = true },
		empty_quiver = { Count = 20, Columns = 5, Fps = 10, Loop = true },
		target_hit_overlay = { Count = 12, Columns = 4, Fps = 32 },
		surface_hit_overlay = { Count = 8, Columns = 4, Fps = 25 },
	},
}

return Config
