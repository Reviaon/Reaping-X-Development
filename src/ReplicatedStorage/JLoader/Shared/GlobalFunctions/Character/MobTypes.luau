export type Evade = {
	range: number,
	safe: number,
	watch: number,
	watch_time: { number },
	distance: number,
	speed: string | number,
	refresh: number,
	startle: number,
	fan: { number },
	predators: { string },
}

export type SleepAnimations = {
	lie: string,
	loop: string,
	wake: string,
}

export type Sleep = {
	chance: number,
	wake_range: number,
	wake_speed: number,
	resettle: number | false,
	blend: number,
	animations: SleepAnimations,
}

export type Gait = {
	at: { number },
	shake: string,
	sound: string?,
}

export type Footsteps = {
	gaits: { [string]: Gait },
	range: number,
	min_weight: number,
}

export type Notice = {
	visual: string,
	emit: string?,
	head: string,
	offset: Vector3,
	cooldown: number,
	lifetime: number,
}

export type Confuse = Notice & {
	range: number,
}

export type Scatter = {
	run: { number },
	spread: number,
	reposition_arc: { number },
	settle: number | { number },
	delay: number | { number } | nil,
	stagger: number?,
	apart: number?,
}

export type Gnaw = {
	animation: string,
	visual: string?,
	marker: string,
	damage: number,
	remaining: number,
	distance: number,
	gnawers: number,
	gap: number?,
	speed: string | number,
	scatter: Scatter,
}

export type Howl = {
	animation: string,
	visual: string?,
	cooldown: { number },
	range: number,
	pack: number,
	quiet: number,
}

export type Vault = {
	height: number?,
	step: number?,
	clearance: number?,
	length_clear: number?,
	span: number?,
	drop: number?,
	look: number?,
	takeoff: number?,
	min_speed: number?,
	gravity: number?,
	launch: (string | number)?,
	cooldown: number?,
	animation: string?,
	lift: number?,
	land: number?,
	blend: number?,
}

export type SoftAggro = {
	range: number?,
	reach: number,
	speed: string | number,
	time: number,
	radius: number,
	pack: number,
}

export type Sneak = {
	notice: number,
	forget: number,
	lose: number,
}

export type TempoStrafe = {
	time: { number },
	step: number,
	speed: string | number,
}

export type TempoBack = {
	distance: { number },
	speed: string | number,
}

export type TempoSetup = {
	ability: string,
	chance: number,
	margin: number,
	speed: string | number,
	hold: number,
}

export type Tempo = {
	flurry: { number },
	moves: { [string]: number },
	strafe: TempoStrafe,
	back: TempoBack,
	setup: TempoSetup | false,
}

export type Stance = {
	range: number,
	leave: number,
	enter: string,
	exit: string,
	enter_speed: number,
	exit_speed: number,
	blend: number,
}

export type Nip = {
	first: { number },
	every: { number },
	damage: number,
	animation: string?,
	visual: string?,
	windup: number,
	recovery: number,
	reach: number,
	speed: number,
	approach: number,
}

export type Lurk = {
	band: { number },
	nip: Nip,
}

export type Alert = {
	animation: string,
	speed: number?,
	hold: number?,
	visual: string?,
	cooldown: number,
	loop: string?,
	loop_hold: { number }?,
}

export type ClipVisual = string | {
	visual: string,
	every: number?,
	below: number?,
}

export type Flight = {
	altitude: number,
	bob: { number }?,
	climb: number,
	descent: number,
	band: { number },
	speed: string | number,
	dart_speed: (string | number)?,
	agility: number?,
	hold: { number }?,
	moves: { [string]: number },
	pursue_beyond: number?,
	pursue_speed: (string | number)?,
	land: string,
	land_lift: number,
	land_settle: number?,
	pace: number?,
}

export type RagdollSegment = {
	name: string,
	from: string?,
	to: string?,
	chain: { string }?,
	parent: string?,
	across: (number | Vector2 | { number } | { Vector2 })?,
	padding: number?,
	round: boolean?,
	drives: { string }?,
	cone: number?,
	twist: (number | { number })?,
	friction: number?,
}

export type Ragdoll = {
	knockdown: boolean?,
	segments: { RagdollSegment },
}

export type Offer = {
	action: string,
	object: string?,
	reach: number,
	offset: Vector3?,
	press: number?,
}

export type Gesture = {
	start: string?,
	loop: string?,
	duration: number,
	spacing: number?,
	side: number?,
}

export type Answer = Offer & Gesture

export type Greet = {
	range: number,
	circle: { number },
	flight: { [string]: any }?,
	distance: number,
	startup: string?,
	bow: string?,
	hold: { number },
	answer: Answer?,
	follow: { number },
	follow_distance: number,
	follow_altitude: number,
	fly_chance: number,
	cooldown: { number },
	give_up: number,
}

export type Startle = {
	range: number,
	near: number,
	duration: { number },
	altitude: number,
	speed: string | number,
	distance: number,
}

export type Mourn = {
	radius: number,
	kinds: { string }?,
}

export type Cry = {
	start: string,
	loop: string,
	finish: string,
	air: string?,
	air_finish: string?,
	call: number,
	hold: { number },
	air_hold: { number }?,
	every: { number },
	radius: number,
	kinds: { string }?,
	shake: string?,
}

export type Swoop = {
	first: { number },
	every: { number },
}

export type Breather = {
	Kind: string,
	Side: number,
	Distance: number,
	Time: number,
}

return {}
