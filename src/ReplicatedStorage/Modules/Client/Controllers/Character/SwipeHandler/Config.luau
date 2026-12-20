local Types = require("./Types")

return {
	Animation = "Swipe", --@ Under Storage.Animations (`Player.Interaction.Swipe`, place-only): the right hand swiping an item up (Jae's HandSwipe)
	Priority = Enum.AnimationPriority.Action3, --@ Over the weapon idles (Action, the bow's Action2), block idle, sprint, land and slide, which at the same priority blended into it and twisted the arm; under attacks, rolls, recovery and pair scenes (Action4)
	Fade = 0.1, --@ Seconds it fades in and out over
	Speed = 1,

	Reach = { --@ The arm is turned onto the item for the reach only (Jae: the limb oriented toward the object, the clip still intact): around the reach the clip's own shoulder motion is rotated by the turn that takes its reach onto the item, then let go so the pull in to the chest, the hold and the return play exactly as authored; seconds are into the 1 s clip
		Torso = "Torso", --@ The part the shoulder joint hangs from
		Joint = "Right Shoulder", --@ The Motor6D turned
		Aim = Vector3.new(0, -0.37, -0.93), --@ Where the clip's arm points at its reach (0.17 s, hand fully out), against the torso: forward and 22° down; after it the hand pulls in to the chest by 0.25 s
		Across = 45, --@ Degrees left of forward the right arm reaches across at most; past it the arm goes through the torso, so items further left are reached at this angle
		From = 0, --@ When the turn starts coming in, from the arm at rest
		Full = 0.12, --@ When it's fully turned, just before the reach
		Hold = 0.17, --@ Until when it stays fully turned: the reach itself
		Gone = 0.27, --@ When it's let go, as the hand arrives at the chest; held any longer, the turned pull in ends behind the back or out at the side
		Weight = 1, --@ How fully it's turned at its most
	},
} :: Types.Config
