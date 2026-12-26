local RootMotion = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Character/RootMotion")

export type State = "Run" | "Hang" | "Shimmy" | "Reach" | "Lunge" | "Dyno" | "PullUp" | "Catch"
export type Side = "Left" | "Right"

export type Corner = {
	Center: Vector3,
	From: number,
	To: number,
	FromOff: number,
	ToOff: number,
	Dot: number,
	Turn: number,
	Outer: boolean,
	Square: boolean,
	Gentle: boolean,
	Face: Vector2,
	Length: number,
}

export type Edge = {
	To: Node,
	Kind: "Shimmy" | "Reach" | "Leap",
	Direction: Vector3,
	Distance: number,
	Corner: Corner?,
	Face: Vector2?,
	Open: boolean?, --@ Whether a body fits the whole way, once looked at
	Arc: number?, --@ Studs it swings out on that way
}

export type Node = {
	Position: Vector3,
	Normal: Vector3,
	Right: Vector3,
	Kind: "Ledge" | "Hold",
	Out: number, --@ How far off the face the root hangs here
	Stand: (Vector3 | false)?, --@ Where the root ends up over the top, once looked at
	Fall: number?, --@ Studs down from there to the ground, past a wall too thin to stand on
	Low: number?, --@ Height the body is already at, for a wall gone over from the ground
	Speed: number?, --@ Studs/s the body already has up the wall, for a leap out of a run
	Part: BasePart,
	Frame: CFrame,
	Cell: Vector3,
	Seen: number,
	Edges: { [Node]: Edge },
	Checked: { [Node]: boolean },
	Linked: number,
	Overhang: boolean?,
}

export type Patch = { Position: Vector3, Normal: Vector3, Key: string }

export type Hand = { Lift: number, Plant: number, Out: number, In: number }
export type Hands = { Lead: Hand, Trail: Hand }
export type HandFrames = { Lead: { Lift: number, Plant: number }, Trail: { Lift: number, Plant: number }, Fade: { Out: number, In: number } }

export type Step = {
	From: Node,
	To: Node,
	Lead: Side,
	Started: number,
	Total: number,
	Skip: number,
	Hands: Hands,
	Tracks: { [AnimationTrack]: boolean },
	Ends: number,
}

export type LungePath = { Along: { number }, Side: { number }, Out: { number }, Distance: number }

export type Move = {
	Kind: "Shimmy" | "Reach" | "Lunge",
	From: Node,
	To: Node,
	Alpha: number,
	Length: number,
	Side: number,
	Speed: number?,
	Clock: number?,
	Begin: number?,
	Time: number?,
	Total: number?,
	Cuts: number?,
	Path: LungePath?,
	Corner: Corner?,
	Arc: number?,
	Rest: Node?,
}

export type Flight = {
	From: Node,
	Target: Node,
	Mover: RootMotion.Mover,
	Track: AnimationTrack,
	Until: number,
	Velocity: Vector3,
	Onward: boolean?, --@ Out of a run up the wall: with the key still held it goes on over the top
}

export type Run = {
	Normal: Vector3,
	Right: Vector3,
	Speed: number, --@ Studs/s up,
	Across: number, --@ to the right,
	In: number, --@ and toward the wall
	Gap: number?, --@ Studs further from the face than it is run at
	Side: number, --@ How far the keys point along the wall
	Risen: number,
	Budget: number,
	Started: number,
	Loose: number, --@ Seconds the key has been let go for
	LookAt: number,
	Goal: Node?,
	Barred: { [Node]: boolean }, --@ Ledges a leap was found not to reach
}

--@ A clip of a ledge caught out of a fall: seconds long, until the keys count, and the hand it loses
export type Grip = { Clip: string, Length: number, Free: number, Off: { Side: Side, From: number, To: number }? }

export type Catch = {
	Clip: Grip,
	Track: AnimationTrack?,
	Started: number,
	Above: number, --@ Studs over its hang the body still is, or under it
	Speed: number, --@ Studs/s up
	Rate: number,
}

export type Launch = { Clip: string, Path: string, Rate: number, Aim: boolean? }
export type LungeShape = { Clips: { Left: string, Right: string }, Paths: { Left: string, Right: string }, Angle: number, Travel: { From: number, To: number }, Hands: HandFrames }

return {}
