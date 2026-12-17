--[[@
	**PlacementHandler config**: how the placement ghost looks and chases the mouse
	- The ghost springs toward where the mouse points (`Follow`) and tips back when it's yanked, braked or swung round (`Lean`), settling upright
	- Its colour is whether it fits where it's headed, not where it is mid-chase
	- What's put down lands on every client (`Landing`): it drops from above its spot and shakes as it touches down. The server only ever has it at rest
]]
local Types = require("./Types")

return {
	Ghost = {
		Name = "PlacementGhost",
		Folder = { "World", "Visuals" }, --@ Under Workspace
		Material = Enum.Material.Neon,
		Transparency = 0.85,
		Shadow = true,
		Fits = BrickColor.new("Mint").Color, --@ Can be put down here
		Blocked = BrickColor.new("Salmon").Color, --@ Can't
	},

	Reach = 250, --@ Studs the mouse looks into the world for a surface

	Settle = {
		Reach = 6, --@ Studs above and below each footprint corner its ground is looked for
		MaxBend = 40, --@ Degrees the corners may tilt it from the surface under the mouse
	},

	Turn = {
		Key = Enum.KeyCode.R, --@ Tap to turn it a step, hold to spin it
		Step = 45, --@ Degrees per tap
		Hold = 0.2, --@ Seconds held before a press spins instead of stepping
		Spin = 90, --@ Degrees per second while held
	},

	Follow = {
		Stiffness = 140, --@ Pull toward the target per stud
		Damping = 20, --@ Under 2·√Stiffness overshoots slightly
		Turn = 14, --@ How fast it turns to the target's facing
		Snap = 60, --@ Studs away the target can jump before it's moved there at once
		MaxStep = 0.1, --@ Longest frame, in seconds, simulated after a hitch
		SubStep = 1 / 120, --@ Seconds per simulation step
	},

	Lean = {
		PerAccel = 0.0003, --@ Radians of lean per stud/s² it speeds up, slows down or turns by; dragged at a steady speed it stands upright
		MaxAngle = math.rad(5), --@ Most it leans
		Stiffness = 110, --@ Pull toward the lean the acceleration asks for
		Damping = 17, --@ Lower wobbles longer as it settles
	},

	Cooldown = 0.35, --@ Seconds between asks to put it down

	Landing = {
		Height = 1.5, --@ Studs above its spot it appears at
		Fall = 0.14, --@ Seconds it drops straight down, speeding up
		Shake = 0.3, --@ Seconds it shakes after touching down, fading out
		Shift = 0.06, --@ Studs it shakes sideways at most
		Tilt = math.rad(1.5), --@ Most it rocks while shaking
		Rate = 18, --@ Shakes per second
	},
} :: Types.Config
