local RootMotion = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Character/RootMotion")

export type State = "Hang" | "Shimmy" | "Reach" | "Lunge" | "Dyno" | "PullUp"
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
}

export type Launch = { Clip: string, Path: string, Rate: number, Aim: boolean? }
export type LungeShape = { Clips: { Left: string, Right: string }, Paths: { Left: string, Right: string }, Angle: number, Travel: { From: number, To: number }, Hands: HandFrames }

return {}
