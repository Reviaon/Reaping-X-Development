local Types = require("./Types")

return {
	Self = 0.65, --@ How see-through a hidden player's clothing, head, hair and gear are to themselves, on top of whatever the game already fades (LocalTransparencyModifier)
	Covered = 1, --@ How see-through their limbs under clothing are to themselves: gone, so the limb doesn't show through the faded clothing on top of it (Jae). Not faded: hidden as stealth starts and back only once the clothing has faded back in
	Clothing = { --@ How a covered limb is recognised, matching `ClothingService`
		Container = "Clothing", --@ Model inside the character holding the worn pieces, each welded to its limb (the weld's Part0)
		ShowLimb = "ShowLimb", --@ A piece carrying this leaves its limb visible, so it doesn't count as covering it
		Limbs = { "Head", "Torso", "Left Arm", "Right Arm", "Left Leg", "Right Leg" }, --@ Body parts that can be hidden under clothing; the head only under headgear (a helmet)
	},
	Others = 1, --@ How see-through a hidden player is to everyone else; 1 is gone. The grass they move still sways, parts and rustles, since that reads their movement, not their body
	Fade = 0.2, --@ Seconds a body or the icon takes to fade in or out
	Toggles = { "ParticleEmitter", "Trail", "Beam", "BillboardGui", "SurfaceGui", "Highlight", "Light", "Fire", "Smoke", "Sparkles" }, --@ Classes on a hidden player that transparency doesn't reach (body effects, overheads, lights); switched off for other players while hidden, and back to what they were after
	Icon = { --@ Shown only to the hidden player: above their root (not their head, which bobs with the crouch), always on top
		Image = "rbxassetid://71453925326701", --@ Jae's eye-with-a-slash icon; an Image asset id (a Decal id from the Asset Manager won't load); empty shows `Fallback` instead
		Fallback = "HIDDEN", --@ Text shown until `Image` is set
		Size = 0.7, --@ Studs across (halved from 1.4, Jae)
		Height = 4.4, --@ Studs above the root's centre
		Color = Color3.fromRGB(235, 240, 255),
		Transparency = 0.1, --@ At full strength
	},
} :: Types.Config
