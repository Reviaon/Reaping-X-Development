--[[@
	**Door push config**: the hand put on a door as it's opened or shut, and the body behind it
	- **From the swipe:** the way out is the `HandSwipe` clip's own reach (out to the side by 0.1 s, forward by 0.17 s), mirrored for the left arm
	- **Pushing**, when the door goes away from the player: the hand goes with it until it's out of reach. **Pulling**, when it comes toward them: the hand reaches for it and is drawn in across the chest, as the swipe is
	- Seconds are from the prompt; directions are against the torso, for the right arm
]]
local Types = require("./Types")

return {
	Torso = "Torso", --@ The part both shoulders hang from
	Right = { Joint = "Right Shoulder", Sign = 1 }, --@ `Sign`: the side of the torso it's on (1 right, -1 left, which mirrors everything)
	Left = { Joint = "Left Shoulder", Sign = -1 },

	Out = Vector3.new(0.51, -0.86, 0.06), --@ Where the swipe's arm points at 0.1 s, swung out before it reaches

	Times = {
		In = 0.06, --@ The arm has left whatever it was doing
		Out = 0.08, --@ Swung out to `Out`
		Touch = 0.17, --@ On the door
		Least = 0.32, --@ Never lets go of the door sooner than this
		Most = 0.6, --@ Nor later than this
		Return = 0.3, --@ Seconds it takes back to whatever the arm would be doing
	},

	Length = 1.5, --@ Studs from the shoulder to the end of the hand
	Short = 0.1, --@ Studs short of the door the hand stops, so it doesn't go through the glass
	Stretch = 0.6, --@ Most studs the arm comes forward off the shoulder to get there (the swipe's own reach is 1.1, but only for an instant)
	Across = 45, --@ Degrees across the body an arm reaches at most; past it the arm goes through the torso
	Behind = 110, --@ Degrees out to its own side an arm reaches at most
	Past = 25, --@ Degrees further round than `Across` or `Behind` the handle gets before the hand lets it go
	Follow = 1.2, --@ Studs past the arm's full reach a pushed door gets before the hand lets it go on its own

	Pull = {
		Way = Vector3.new(-0.7, -0.05, -0.71), --@ Where the arm ends up pointing, drawn in across the chest (the swipe's at 0.2 s)
		Off = Vector3.new(0, 0, -0.6), --@ Studs it's held off the shoulder there, so it clears the chest
		Seconds = 0.26, --@ From touching the door to drawn in
		Nearer = 0.5, --@ Studs nearer the player the handle must end up for it to be a pull
	},

	Body = { --@ The torso turns and leans into it, over legs that stay where they are
		Joint = "RootJoint", --@ Under the character's root part
		Hips = { "Right Hip", "Left Hip" }, --@ Under the torso
		Owner = "RootJointOwner", --@ Character attribute set while something else has the root joint (the swim); the body is left alone then
		Waist = Vector3.new(0, -1, 0), --@ Where it bends, against the torso
		Easy = NumberRange.new(-20, 55), --@ Degrees out to the arm's side it reaches without the torso turning to help
		Turn = 40, --@ Most degrees the torso turns toward a handle outside that
		Rate = 14, --@ How quickly it does (each second, so a handle swept close past the body doesn't snap it round)
		Wind = 10, --@ Degrees the shoulder draws back as the arm swings out
		Drive = 16, --@ Degrees the shoulder drives in behind a push, or draws back with a pull
		Lean = 9, --@ Degrees it leans into a push
		Back = 6, --@ Degrees it leans back from a pull
		Seconds = 0.12, --@ From the touch to fully driven
	},

	Yields = Enum.AnimationPriority.Action4, --@ Attacks, rolls, recovery and pair scenes play at this and take the arm back
} :: Types.Config
