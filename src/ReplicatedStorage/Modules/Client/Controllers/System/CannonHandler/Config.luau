return {
	Sound = "Environment.TributeDeathSfx", --@ SoundService path of one cannon announcement (Storage.Sounds.Environment, place-only); played flat, its reverb is baked in

	Blast = 60, --@ PlaybackLoudness (0-1000) that marks the cannon's blast starting; the authored clip at volume 0.5 rumbles under 5, then peaks near 480 at 0.7 s
	Tail = 0.3, --@ Share of the blast's peak loudness under which the blast has passed and the rest is reverb
	Settle = 0.15, --@ Seconds the loudness must stay under that share, so a dip inside the blast doesn't count
	Latest = 2, --@ Seconds into the clip after which the blast counts as passed even if it was never heard (muted or silent playback)
	Stuck = 8, --@ Seconds after starting that an announcement that never got going is given up on

	Fade = 0.5, --@ Seconds the leftover reverb fades over before the next queued cannon starts; with nothing queued it rings out in full
}
