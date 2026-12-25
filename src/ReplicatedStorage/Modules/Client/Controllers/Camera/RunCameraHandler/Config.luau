local Types = require("./Types")

return {
	Track = "SprintTrack", --@ Controller key holding the playing sprint clip; its place in the stride is the camera's
	Hold = "Run", --@ Name the view is held under (`CameraHandler:HoldOffset`)

	Drop = 0.06, --@ Studs the view gives as each foot lands. Four times this was sickening
	Late = 0.02, --@ Share of a stride it runs behind the foot

	FullSpeed = 35, --@ Studs/s of real ground speed at which it is all there, so running into a wall stops the view too
	LeastSpeed = 14, --@ Under this there is none
	EaseIn = 4, --@ How quickly it comes up once the legs are running
	EaseOut = 7, --@ How quickly it goes on a stop or a jump
} :: Types.Config
