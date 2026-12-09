export type Config = {
	Presets: { string },
	Fade: TweenInfo,
	ClockOwned: { [string]: boolean },
	ZonePoll: number,
	SoundFade: number,
	Visuals: { string },
	VisualsFolder: { string },
	VisualLinger: number,
	Properties: { [string]: { string } },
}

export type Volume = {
	Part: BasePart,
	Zone: string,
	Priority: number,
	Size: number,
}

return {}
