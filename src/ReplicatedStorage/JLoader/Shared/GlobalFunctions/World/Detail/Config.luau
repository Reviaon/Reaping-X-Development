local Types = require("./Types")

return {
	Enabled = true, --@ False holds the scale at 1
	Floor = 45, --@ Frames a second under which detail is shed
	Ceiling = 52, --@ Frames a second over which detail is given back; under 60 so a capped client still recovers
	Interval = 2, --@ Seconds each judgement is measured over
	Patience = 2, --@ Judgements in a row under the floor before anything is shed, so one hitch sheds nothing
	Warmup = 50, --@ Seconds after joining before anything is judged; loading says nothing about the frame rate
	Drop = 0.15, --@ Shed per judgement under the floor
	Raise = 0.05, --@ Given back per judgement over the ceiling
	RaiseWait = 20, --@ Seconds after a drop before anything is given back, so it doesn't see-saw
	Min = 0.25, --@ The least the scale falls to
	LimitAttribute = "DetailLimit", --@ On the LocalPlayer: a 0–1 ceiling a settings menu can write; absent is 1
	ScaleAttribute = "DetailScale", --@ On the LocalPlayer: where the scale is published
} :: Types.Config
