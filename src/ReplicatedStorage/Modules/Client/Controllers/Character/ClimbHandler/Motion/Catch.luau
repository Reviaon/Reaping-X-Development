--[[@
	**Catch**: a ledge taken out of a fall, with the weight of the fall in it
	- **On the way down** the hands go out for a ledge the body is about to pass (`Brace`), so a flailing body reaches before it holds
	- **The arms take the speed:** the body comes down past its hang and is drawn back up under it, softer the slower it came. Nothing stops at once
	- **From `Torn` studs** one hand is torn off. The body swings open on the arm that held, comes back into the wall and gets its grip back
	- **The keys do nothing** until the clip's `Free`. From then they cut the rest of it short, and a Space pressed too early goes off
	- The clips are made by `tools/climb-catch.luau`; the times here are theirs
]]
local FallLibrary = require("@game/ReplicatedStorage/Libraries/CharacterLibrary/FallLibrary")
local Types = require("../Types")

type Node = Types.Node
type Side = Types.Side

return function(ClimbHandler)
	local Settings = ClimbHandler.Settings
	local Weight = Settings.Catch.Weight
	local Brace = Weight.Brace
	local FLAT = Vector3.new(1, 0, 1)
	local UP = Vector3.yAxis
	local PAST = math.exp(1) --@ A critically damped body struck at speed `v` goes `v / rate / e` past its rest

	local random = Random.new()

	--@ A body that bumps the wall a frame before the hands have it still fell as far
	function ClimbHandler:_fell(down: number)
		local now = os.clock()

		if down >= (self.Down or 0) or now - (self.DownAt or 0) > Weight.Bump then
			self.Down, self.DownAt = down, now
		end
	end

	--@ Studs/s down it is falling, if that is fast enough for the arms to feel
	function ClimbHandler:_heavy(): number?
		local down = self.Down

		return if down and down >= Weight.From then down else nil
	end

	--@ A ledge the hands will be level with in a moment, the way the body is falling
	function ClimbHandler:_coming(toward: Vector3, down: number): boolean
		local root: BasePart = self.Root
		local drift = root.AssemblyLinearVelocity * FLAT
		local far = down * Brace.Ahead
		local middle = root.Position + UP * (Brace.Level - far / 2) + drift * (Brace.Ahead / 2)

		for _, node: Node in self:_within(middle, far / 2 + drift.Magnitude * Brace.Ahead / 2 + Settings.Catch.Across) do
			local offset = node.Position - root.Position
			local after = (Brace.Level - offset.Y) / down

			if after < 0 or after > Brace.Ahead or -node.Normal:Dot(toward) < Settings.Catch.Facing then continue end
			if (offset * FLAT - drift * after).Magnitude <= Settings.Catch.Across then return true end
		end

		return false
	end

	function ClimbHandler:_brace(toward: Vector3, down: number)
		if not self:_coming(toward, down) then return end

		self.BracedUntil = os.clock() + Brace.Linger
		if self.Bracing then return end

		local track: AnimationTrack? = self:_track(Brace.Clip)
		if not track then return end

		track.Priority = Settings.Priority
		track.Looped = true
		track:Play(Brace.Fade)
		self.Bracing = track
	end

	function ClimbHandler:_unbrace(fade: number?)
		if not self.Bracing then return end

		self.Bracing:Stop(fade or Settings.Fade)
		self.Bracing = nil
	end

	function ClimbHandler:_catch(node: Node, velocity: Vector3, speed: number)
		self:_attach(node, velocity)

		local offset: Vector3 = self.SwingOffset
		local down = math.max(-velocity.Y, speed / 2)
		local above = offset.Y
		local stretch = math.max(Weight.Stretch + math.min(above, 0), Weight.Stretch / 3)
		local grip = if FallLibrary.Of(speed) < Weight.Torn then "Both" elseif random:NextInteger(0, 1) == 0 then "Left" else "Right"
		local clip: Types.Grip = Weight.Clips[grip]
		local track = self:_shot(clip.Clip, 1, Weight.Fade)

		self.SwingOffset = offset * FLAT
		self.SwingVelocity *= FLAT

		self.Catch = {
			Clip = clip,
			Track = track,
			Started = os.clock(),
			Above = above,
			Speed = -down,
			Rate = math.max(down / (math.max(above, 0) + PAST * stretch), Weight.Least),
		} :: Types.Catch

		self:_unbrace(Weight.Fade)
		self:_setState("Catch")
		self:_stepCatch(1 / 60)
	end

	--@ How much of a hand the clip has on the ledge
	function ClimbHandler:_gripOf(side: Side): number
		local catch: Types.Catch = self.Catch
		local off = catch.Clip.Off
		local now = os.clock() - catch.Started
		local taken = math.clamp(now / Weight.Grip, 0, 1)

		if not off or off.Side ~= side then return taken end

		return math.min(taken, math.max(math.clamp((off.From - now) / Weight.Grip, 0, 1), math.clamp((now - off.To) / Weight.Grip + 1, 0, 1)))
	end

	function ClimbHandler:_stepCatch(deltaTime: number)
		local catch: Types.Catch = self.Catch
		local node: Node = self.Node

		if not self:_solid(node) or self:_taken(deltaTime) then
			self:_fall()
			return
		end

		node.Seen = os.clock()

		local rate = catch.Rate
		local push = catch.Speed + rate * catch.Above
		local left = math.exp(-rate * deltaTime)
		local above = (catch.Above + push * deltaTime) * left

		catch.Speed = push * left - rate * above
		catch.Above = above

		self:_swing(node.Normal, deltaTime)
		self.Held = self:_hangPoint(node) + self.SwingOffset + UP * above
		self.Align.Responsiveness = Settings.Mover.Path
		self.Align.Position = self.Held
		self.Orient.CFrame = ClimbHandler.Facing(Vector3.zero, node.Normal)

		local now = os.clock() - catch.Started
		local input: Vector2 = self:_input()
		local wanted = now >= catch.Clip.Free and (self.LeapAt ~= nil or input.Magnitude > 0)

		if input.Y >= 0 then
			self.Eased = true
		end

		if wanted or now >= catch.Clip.Length - Settings.Fade then
			self:_settle(wanted)
		end
	end

	--@ On to the hang, with whatever is left of the drop still to swing through
	function ClimbHandler:_settle(wanted: boolean)
		local catch: Types.Catch = self.Catch

		self.Catch = nil
		self.SwingOffset += UP * catch.Above
		self.SwingVelocity += UP * catch.Speed
		self:_endShot()
		self:_setState("Hang")
		self:_loop("Hang", self.Node)

		if wanted and self.LeapAt then
			self.LeapAt = os.clock()
		end
	end
end
