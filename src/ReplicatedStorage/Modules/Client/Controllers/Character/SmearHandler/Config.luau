local Types = require("./Types")

local LEGS = { "Left Leg", "Right Leg" }
local LIMBS = { "Left Arm", "Right Arm", "Left Leg", "Right Leg" }

return {
	Animations = { "Storage", "Animations" },
	Live = { "World", "Live" },
	Parent = { "World", "Visuals" },
	Clothing = "Clothing", --@ Model in a character holding the worn pieces, each welded to its limb (the weld's Part0)
	Step = "Smears",
	Priority = Enum.RenderPriority.Last.Value + 20, --@ After everything that poses or places a body

	Pool = 5, --@ Characters that can smear at once
	Range = 90, --@ Studs from the camera a smear is drawn within
	Bounds = Vector3.new(24, 24, 24), --@ Studs round the root the mesh may reach

	Torso = "Torso",
	Limbs = LIMBS,

	Floor = 34, --@ Studs a second a limb's end must move, against its own body, before its trailing edge tears
	Settle = 0.6, --@ Share of that it must fall under before the swing counts as over
	Skin = 0.08, --@ Studs the clothing stands off its limb
	Look = 1 / 40, --@ Seconds its speed is measured over
	History = 0.32, --@ Seconds of poses kept
	Still = 8, --@ Studs a second under which a limb counts as resting, which is where its stroke began
	MinWeight = 0.3, --@ Weight a clip needs before its limbs smear
	Hidden = 0.5, --@ `LocalTransparencyModifier` a limb's clothing stops smearing at (first person, stealth)

	Mesh = { Rows = 14, Patches = 3, Stations = 5 }, --@ Slivers along a limb, ragged patches along its path, and points along a sliver

	Teeth = { --@ The torn trailing edge before and after a drawing: stiff, on the limb, never stretching
		Long = 0.5, --@ Longest tooth, in studs
		Full = 40, --@ Studs a second over `Floor` that gives the longest ones
		Least = 0.35, --@ Share of `Long` they start at
		Uneven = NumberRange.new(0.15, 1),
		Lean = 0.7, --@ How much shorter they get toward the joint
		Sunk = 0.12, --@ Studs each is rooted inside the clothing
		Point = 0.5, --@ How much narrower its tip is than its root
		Every = 1 / 24, --@ Seconds one set is kept, like a drawing
		Shade = NumberRange.new(1, 1.35), --@ Times as bright as the cloth each is, so neighbours show apart
		SideOn = 0.6, --@ For a `Calm` clip: teeth are drawn only while the limb crosses the view. This is the most (0 to 1) it may point at the camera, where teeth would only show as a flat panel
	},

	Slash = { --@ The smear drawing: for one held moment the limb is gone and ragged slashes fill the path it crossed
		Speed = 95, --@ Studs a second a swing must peak at to earn one
		Hold = 0.045, --@ Seconds it is held. It is drawn once and never moves, so nothing stretches
		Rest = 0.11, --@ Seconds before a limb still swinging can have another
		Least = 1.3, --@ Studs it must have swept
		Most = 6.5, --@ Longest path one covers
		Past = 0.9, --@ Drawn once the speed falls to this share of its peak, so it covers the fast part
		Join = 0.65, --@ Share of what it needs that a limb must have to join another limb's drawing, so the body smears as one
		Samples = 13, --@ Poses worked out along the path
		Half = NumberRange.new(0.45, 0.8), --@ Studs a patch reaches each way along the path
		Old = 0.5, --@ Size of the oldest patch against the newest
		Shift = NumberRange.new(-0.07, 0.07), --@ Share of the path a patch is moved by, so no two drawings match
		Ragged = NumberRange.new(0.3, 1.25), --@ Times `Half` each sliver of a patch really reaches: its torn sides
		Fill = NumberRange.new(0.45, 1), --@ Times its share of the limb a sliver is tall; under 1 leaves a slit
		Wide = NumberRange.new(0.45, 0.9), --@ Times the limb's width a sliver is, set to one side at random, so it is as torn from behind as from the side
		Gap = 0.14, --@ Chance a sliver is missing
		Shade = NumberRange.new(1.15, 1.75), --@ The same for slivers: over 1, because many face away from the light
		Arcs = { --@ Thin crescents along the path, each in place of one row: `Out` is how far along the limb (1 is its end), `From` and `To` shares of the path, `Thick` studs, `Wide` a share of the limb's width
			{ Out = 1.08, From = 0, To = 1, Thick = 0.1, Wide = 0.16 },
			{ Out = 0.72, From = 0.2, To = 0.85, Thick = 0.08, Wide = 0.22 },
		},
	},

	Color = { --@ A strip takes the colour of the very spot it is torn from: `Colours` holds each worn piece's, and bare skin is the limb's own
		Material = Enum.Material.Rubber, --@ A smooth, matt one: SmoothPlastic reflects the sky, which turned a burgundy sleeve's strips navy
		Attribute = "SmearColor", --@ Color3 on a clothing piece that overrides its measured colours
	},

	Moves = { --@ Groups of clips whose limbs smear, by name under `Storage.Animations`; `On` switches a whole group. A field left out takes the number above. Weapon swings are left out: theirs is in the weapon's own VFX
		Fighting = {
			On = true,
			Clips = {
				MeleeAttack1 = {},
				MeleeAttack2 = {},
				MeleeAttack3 = {},
				MeleeAttack4 = {},
				MeleeAttack5 = {},
				MeleeAttack6 = {},
				Push = { Floor = 24, Slash = 45 },
				SprintPush = { Floor = 24, Slash = 45 },
				TackleDive = { Floor = 26, Slash = 45 },
				TackleMiss = { Floor = 26, Slash = 45 },
				TackleHitAttacker = { Floor = 24, Slash = 45 },
			},
		},

		Movement = { --@ Off since playtesters took it for a dropped frame rate, and it did not suit the game's style
			On = false,
			Clips = {
				UniversalSprintAnim = { Floor = 24, Calm = true, Limbs = LIMBS, Under = LEGS }, --@ `Calm`: for a clip that loops. The limb never goes, and it keeps one set of teeth a swing in its true colour, because drawings on every stride flicker. `Under`: the limbs that still smear while a stronger clip (a held weapon) has the rest
				UniversalJumpAnim = { Floor = 24, Slash = 40 },
				UniversalSprintJump = { Floor = 24, Slash = 60, Most = 4, Leap = { 0.08, 0.2 } }, --@ `Leap`: moments of the clip, in seconds, that every limb is drawn, along its path through the air, body and all. For a leap, where the body is fast and the limbs are not. Also the jump out of a slide
				UniversalSprintFall = { Floor = 26, Calm = true, Under = LEGS },
				UniversalLightLand = { Floor = 24, Slash = 45 },
				UniversalHeavyLand = { Floor = 26, Slash = 45 },
				DiveForward = { Floor = 26, Slash = 45 },
				DiveLeft = { Floor = 26, Slash = 45 },
				DiveRight = { Floor = 26, Slash = 45 },
				DiveBackward = { Floor = 26, Slash = 45 },
				SlideWindup = { Floor = 24, Slash = 45 },
				SwimBoost = { Floor = 30, Slash = 45 },
				SwimDive = { Floor = 30, Slash = 45 },
				SwimDive2 = { Floor = 30, Slash = 45 },
				UniversalRecoveryAnimation = { Floor = 26, Slash = 45 },
			},
		},
	},
} :: Types.Config
