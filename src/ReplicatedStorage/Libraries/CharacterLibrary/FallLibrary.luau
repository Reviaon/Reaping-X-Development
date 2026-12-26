--[[@
	**FallLibrary**: what a fall does to a body, the one rule the server hurts by and each client lands by
	- **Free** up to `Safe`, the drop a run starts rolling out of (`RollHandler`) and the most the automatic vault goes over (`ClimbHandler`)
	- **Landed on the feet** up to `Limp`: it takes a share of full health that grows evenly, and a roll takes `Rolled` studs out of it
	- **Past that** nobody lands it. The body goes limp (`FallService/Limp`), and from `Deadly` it doesn't get up
	- **`Of`** turns a speed into the studs it takes to fall that fast, so either one can be asked about
	- **`Follow`** tells when a fall ends and how far it was, given a body's downward speed and height every frame; the server hurts by it, and each client hears a limp body land by it
	  - Height plus `Of(speed)` stays the same all the way down a free fall: where it began. So a late, skipped or lagging frame loses none of it
	  - A fall counts from `Falling` on, so running down a slope never adds up to one, and no body is told it fell much further than its speed says
]]
export type Fall = {
	Speed: number,
	Top: number,
	At: number,
}

local FallLibrary = {
	Safe = 16, --@ Studs fallen from the highest point. A sprint jump falls about 10.6 on level ground, and 13 down a slope
	Rolled = 14, --@ Studs
	Limp = 40, --@ Studs; 44% of full health
	Deadly = 70, --@ Studs

	Falling = 40, --@ Studs/s downward from which a body is falling; a sprint down a steep slope sinks at 25, and a standing jump lands at 54
	Stopped = 0.25, --@ It has landed once it is down to this share of its fastest,
	Window = 0.6, --@ within this many seconds of falling. Slowed over longer than that, it was not the ground that stopped it
	Trust = 1.5, --@ Times the studs its speed says that a fall may be told as; a copy of a body can miss its last frames
}

function FallLibrary.Of(speed: number): number
	local down = math.max(speed, 0)

	return down * down / (2 * workspace.Gravity)
end

function FallLibrary.Hurts(speed: number): boolean
	return FallLibrary.Of(speed) > FallLibrary.Safe
end

function FallLibrary.Harm(fallen: number, rolled: boolean?): number
	local free = FallLibrary.Safe + (if rolled and fallen < FallLibrary.Limp then FallLibrary.Rolled else 0)

	return math.clamp((fallen - free) / (FallLibrary.Deadly - FallLibrary.Safe), 0, 1)
end

function FallLibrary.New(): Fall
	return { Speed = 0, Top = -math.huge, At = 0 }
end

--@ Studs the fall was worth on the frame it ends, else 0. `falling` is the speed it counts from, where less than a real fall matters
function FallLibrary.Follow(fall: Fall, down: number, height: number, now: number, falling: number?): number
	if down >= (falling or FallLibrary.Falling) then
		fall.Speed = math.max(fall.Speed, down)
		fall.Top = math.max(fall.Top, height + FallLibrary.Of(down))
		fall.At = now
		return 0
	end

	if fall.Speed == 0 then return 0 end

	local over = now - fall.At > FallLibrary.Window
	if not over and down > fall.Speed * FallLibrary.Stopped then return 0 end

	local fallen = if over then 0 else math.min(fall.Top - height, FallLibrary.Of(fall.Speed) * FallLibrary.Trust)

	fall.Speed, fall.Top = 0, -math.huge

	return math.max(fallen, 0)
end

return FallLibrary
