--[[@
	**Hearing**: a wolf that hears a player goes for them, walls and grass or not
	- **Close** (`aggro`): it attacks whoever made the sound at once, and the pack with it
	- **Further** (`hunt`): the pack goes to where the sound came from, at a run and then quietly, and looks round for them
	- **Louder carries further:** both reaches are full for a shout and `quiet` of that for a mutter
	- **Reckless players bring them:** running, fighting, falling and building carry further the more of it they do (`NoiseService/Racket`)
	- **Led astray:** breaking glass and landing arrows belong to nobody, so the pack goes to look there
]]
local MobTypes = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Character/MobTypes")

local hearing: MobTypes.Hearing = {
	kinds = { --@ Noise kinds it listens for (`NoiseService/Kinds`), and the studs each carries at full loudness; `quiet` in one replaces the one below for it
		Voice = { aggro = 110, hunt = 450 },
		Running = { aggro = 45, hunt = 280, quiet = 0 },
		Fall = { aggro = 45, hunt = 200, quiet = 0.2 },
		Splash = { aggro = 45, hunt = 200, quiet = 0.2 },
		Swing = { aggro = 35, hunt = 160, quiet = 0 },
		Blow = { aggro = 60, hunt = 300, quiet = 0 },
		Shot = { aggro = 25, hunt = 100, quiet = 0 },
		Building = { aggro = 40, hunt = 200, quiet = 0 },
		Impact = { aggro = 0, hunt = 130 },
		Glass = { aggro = 0, hunt = 380 },
		Gunfire = { aggro = 0, hunt = 450 },
	},
	quiet = 0.7, --@ Share of those studs the faintest noise still carries
	refresh = 1.2, --@ Seconds between acting on the same source again
	blur = 0.12, --@ How far off it places a distant sound, as a share of how far away it was
	pack = 120, --@ Studs: packmates this close go along
	speed = "run_speed", --@ Speed key or studs/s it sets off toward a distant sound at
	ease = 55, --@ Studs from the place at which it drops to a walk, so it arrives quietly
	time = 18, --@ Seconds it looks for who made it
	radius = 20, --@ Studs round the place it looks through
}

return hearing
