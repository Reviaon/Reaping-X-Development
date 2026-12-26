--[[@
	**SoundService config**: where sounds are found and how they play when an entry leaves a setting out
	- **Library:** `ReplicatedStorage.Libraries.<Library>`; a sound's path is its folders, module and keys joined by `Separator`
	  - e.g. `Weapons/Dagger.luau`'s `Hit` is `Weapons.Dagger.Hit`
	- **Defaults:** fill whatever neither the entry nor the `Play` call sets
	- **Groups:** one `SoundGroup` per top-level library folder, so a whole category turns up or down together
	  - Made on clients only, for sounds that client plays; a category missing here starts at 1
	  - A `SoundGroup` already in `SoundService` with the category's name is used instead of making one
]]
return {
	Library = "SoundLibrary", --@ Folder under ReplicatedStorage.Libraries
	Templates = { "Storage", "Sounds" }, --@ Under ReplicatedStorage: Sound instances played as they are authored (every property and effect child is copied), so they can be tuned in Studio; a path here overrides the same path in the library
	TemplateTimeout = 10, --@ Seconds to wait for that folder
	Variants = "Variants", --@ Folder attribute: true makes the folder one sound whose Sound children are its takes (`Movement.FootstepsSfx.Grass.Walk`); otherwise every Sound is its own path (`Environment.GrassInteractSfx`)
	PitchAttribute = "Pitch", --@ On a Variants folder or a Sound: share each play strays in pitch either way at random
	StartAttribute = "StartAt", --@ On a Variants folder or a Sound: seconds into the file a play starts (a Sound's own wins)
	LastsAttribute = "Lasts", --@ Seconds of the take heard, on a Sound or its folder; what follows is faded out
	LastsFade = 0.12,
	Separator = ".", --@ Joins path segments

	Defaults = {
		Volume = 0.5, --@ Roblox Sound volume, 0–10
		PlaybackSpeed = 1, --@ Speed and pitch multiplier
		RollOffMinDistance = 8, --@ Studs a placed sound stays at full volume
		RollOffMaxDistance = 90, --@ Studs past which a placed sound is silent
	},

	Groups = {
		Footsteps = 1, --@ SoundGroup volume per category
		Movement = 1,
		Weapons = 1,
		Abilities = 1,
		Mobs = 1,
		Environment = 1,
		Weather = 1,
		Underwater = 1,
	},

	Muffle = { --@ What `Muffle` does to every SoundGroup but `Clear`: an equaliser in decibels, the low band doubling as the volume cut
		LowGain = -9,
		MidGain = -23,
		HighGain = -49,
		Clear = { Underwater = true }, --@ Groups left as they are
	},

	AvoidRepeat = true, --@ A random pick never repeats the variant that path played last
	Resident = "Resident", --@ Folder in SoundService holding one silent, never-played copy of every id a client has preloaded or played, so a new Sound starts at once (~0.01 s) instead of after reloading the file (~0.23 s)
}
