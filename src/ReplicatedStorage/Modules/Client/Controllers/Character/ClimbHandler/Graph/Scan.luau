local Types = require("../Types")

type Node = Types.Node

type Hit = { Position: Vector3, Normal: Vector3, Depth: number, Part: BasePart? }
type Lip = { Position: Vector3, Normal: Vector3, Part: BasePart }

return function(ClimbHandler)
	local Settings = ClimbHandler.Settings
	local Scan = Settings.Scan
	local FLAT = Vector3.new(1, 0, 1)
	local UP = Vector3.yAxis

	local function wallish(normal: Vector3): boolean
		return math.abs(normal.Y) <= Settings.Wall
	end

	--@ Which way a lip faces, by the lips either side of it, so on round or broken rock the body hangs square to where it is. A lone one goes by its own face
	local function facing(run: { Lip }, index: number, normal: Vector3): Vector3
		local before, after = run[index - 1] or run[index], run[index + 1] or run[index]
		local along = (after.Position - before.Position) * FLAT
		local face = if along.Magnitude > 1e-2 then along:Cross(UP) else run[index].Normal * FLAT
		if face.Magnitude < 1e-3 then return normal end

		return if face.Unit:Dot(normal) >= Settings.Graph.MergeFacing then face.Unit else normal
	end

	function ClimbHandler:_found(hit: RaycastResult?, first: boolean?)
		if hit and wallish(hit.Normal) and self:_climbable(hit.Instance) then
			self:_enqueue(hit.Position, hit.Normal, first)
		end
	end

	function ClimbHandler:_seedAir(toward: Vector3)
		local now = os.clock()
		if now < self.NextSeed then return end

		self.NextSeed = now + Scan.Interval
		self:_prune(now)

		local root: BasePart = self.Root
		local rays = self:_rays()
		local travel = math.max(root.AssemblyLinearVelocity:Dot(toward), 0) * Scan.Lead
		local heavy = self:_heavy()

		for _, degrees in Scan.Fan do
			local direction = CFrame.Angles(0, math.rad(degrees), 0) * toward * (Scan.Reach + travel)

			for _, height in Scan.Heights do
				self:_found(workspace:Raycast(root.Position + UP * height, direction, rays), degrees == 0)
			end
		end

		if heavy then
			self:_found(workspace:Raycast(root.Position - UP * heavy * Scan.Below, toward * (Scan.Reach + travel), rays), true)
		end
	end

	function ClimbHandler:_seedHeld()
		local node: Node? = self:_target() or self.Node
		local now = os.clock()
		if not node or (node == self.Seeded and now < self.NextSeed) then return end

		self.Seeded = node
		self.NextSeed = now + Scan.Again
		self:_prune(now)

		local rays = self:_rays()
		local cast = -node.Normal * (Scan.Standoff + Scan.Depth)

		for _, way in Scan.Around do
			local offset = node.Right * (way.X * Scan.Patch) + UP * (way.Y * Scan.Patch - 0.4)
			self:_found(workspace:Raycast(node.Position + offset + node.Normal * Scan.Standoff, cast, rays))
		end

		self:_probeCorners(node)
	end

	function ClimbHandler:_enqueue(position: Vector3, normal: Vector3, first: boolean?)
		local flat = Vector3.new(normal.X, 0, normal.Z)
		if flat.Magnitude < 1e-3 then return end

		flat = flat.Unit

		local size = Scan.Patch
		local right = (-flat):Cross(UP).Unit
		local along, height = position:Dot(right), position.Y
		local column, row = math.floor(along / size), math.floor(height / size)
		local key = `{column},{row},{math.round(position:Dot(flat) / size)}|{math.round(flat.X * 2)},{math.round(flat.Z * 2)}`

		if self.Patches[key] then return end

		self.Patches[key] = os.clock()

		local patch: Types.Patch = {
			Position = position + right * ((column + 0.5) * size - along) + UP * ((row + 0.5) * size - height),
			Normal = flat,
			Key = key,
		}

		table.insert(self.Queue, if first then 1 else #self.Queue + 1, patch)
	end

	--@ One patch is read at a time, over as many frames as the budget makes it
	function ClimbHandler:_drain()
		self.ReadUntil = os.clock() + Scan.Budget

		repeat
			if not self.Reading then
				local patch: Types.Patch? = table.remove(self.Queue, 1)
				if not patch then return end

				self.Reading = { Patch = patch, Thread = coroutine.create(self._scanPatch) }
			end

			local reading = self.Reading
			local ok, problem = coroutine.resume(reading.Thread, self, reading.Patch)

			if not ok then
				warn(`[{script.Name}]: {problem}`)
			end

			if coroutine.status(reading.Thread) == "dead" then
				self.Reading = nil
			end
		until os.clock() >= self.ReadUntil
	end

	function ClimbHandler:_breathe()
		if os.clock() >= self.ReadUntil then
			coroutine.yield()
		end
	end

	--@ The lip over a point on the face: as high as the top just behind it, and as far out as the face is right under that
	function ClimbHandler:_findTop(position: Vector3, normal: Vector3): Lip?
		local rays = self:_rays()

		for _, inset in Scan.Insets do
			local top = workspace:Raycast(position - normal * inset + UP * Scan.Above, -UP * (Scan.Above + Scan.Pitch), rays)
			if not top or top.Normal.Y <= Settings.Top or not self:_climbable(top.Instance) then continue end

			local under = Vector3.new(position.X, top.Position.Y - Scan.Under, position.Z)
			local edge = workspace:Raycast(under + normal, -normal * (1 + inset), rays)
			local at = if edge and wallish(edge.Normal) then edge else nil

			return {
				Position = if at then Vector3.new(at.Position.X, top.Position.Y, at.Position.Z) else Vector3.new(position.X, top.Position.Y, position.Z),
				Normal = if at then at.Normal else normal,
				Part = top.Instance :: BasePart,
			}
		end

		return nil
	end

	--@ A lip with the ones right beside it, and which of them it is
	function ClimbHandler:_beside(lip: Lip, normal: Vector3): ({ Lip }, number)
		local rays = self:_rays()
		local right = (-normal):Cross(UP).Unit
		local run, index = { lip }, 1

		for _, side in { -1, 1 } do
			local from = lip.Position + right * (side * Scan.Pitch) - UP * Scan.Under + normal * Scan.Standoff
			local hit = workspace:Raycast(from, -normal * (Scan.Standoff + Scan.Break), rays)
			local other: Lip? = if hit and wallish(hit.Normal) then self:_findTop(hit.Position, normal) else nil
			if not other or math.abs(other.Position.Y - lip.Position.Y) > Scan.Slack then continue end

			if side < 0 then
				table.insert(run, 1, other)
				index = 2
			else
				table.insert(run, other)
			end
		end

		return run, index
	end

	--@ The lips right in front of a body in the air, read at once instead of with their patch: a fall past a ledge is over before the patch would be
	function ClimbHandler:_touch(toward: Vector3): boolean
		local now = os.clock()
		if now < (self.TouchedAt or 0) then return false end

		local root: BasePart = self.Root
		self.TouchedAt = if root.AssemblyLinearVelocity.Y > -Scan.Touch.Fast then now + Scan.Touch.Interval else now

		local rays = self:_rays()
		local added = false

		for _, height in Scan.Touch.Heights do
			local hit = workspace:Raycast(root.Position + UP * height, toward * Scan.Touch.Reach, rays)
			if not hit or not wallish(hit.Normal) or not self:_climbable(hit.Instance) then continue end

			if self:_read(hit) then
				added = true
			end
		end

		return added
	end

	--@ The lip over one point on a face, kept as a hold
	function ClimbHandler:_read(hit: RaycastResult): boolean
		local normal = (hit.Normal * FLAT).Unit
		local lip: Lip? = self:_findTop(hit.Position, normal)
		if not lip then return false end

		local run, index = self:_beside(lip, normal)

		return self:_addNode(if #run >= Scan.Run then "Ledge" else "Hold", lip, facing(run, index, normal))
	end

	--@ Every lip straight up a wall about to be run, read at once: the run is planned on them. What is to either side comes with the patches
	function ClimbHandler:_readUp(toward: Vector3, reach: number, high: number)
		local rays = self:_rays()
		local position = self.Root.Position
		local below: RaycastResult? = nil

		for height = 0, high + Scan.Up.Pitch, Scan.Up.Pitch do
			local hit = workspace:Raycast(position + UP * height, toward * reach, rays)
			local ends = not hit or hit.Distance - (if below then below.Distance else 0) >= Scan.Lip

			if below and ends and wallish(below.Normal) and self:_climbable(below.Instance) then
				self:_read(below)
			end

			if hit and height % Scan.Up.Every < Scan.Up.Pitch then
				self:_found(hit, true)
			end

			below = hit
		end
	end

	function ClimbHandler:_scanPatch(patch: Types.Patch)
		local rays = self:_rays()
		local normal = patch.Normal
		local right = (-normal):Cross(UP).Unit
		local count = math.floor(Scan.Half / Scan.Pitch)
		local plane = patch.Position + normal * Scan.Standoff
		local cast = -normal * (Scan.Standoff + Scan.Depth)

		local runs: { { Lip } } = {}
		local open: { { Lip } } = {}

		for column = -count, count do
			local line: { [number]: Hit | false } = {}

			for row = -count, count do
				local hit = workspace:Raycast(plane + (right * column + UP * row) * Scan.Pitch, cast, rays)

				line[row] = if hit
					then {
						Position = hit.Position,
						Normal = hit.Normal,
						Depth = hit.Distance,
						Part = if self:_climbable(hit.Instance) then hit.Instance :: BasePart else nil,
					}
					else false
			end

			local carried: { [{ Lip }]: boolean } = {}
			local continued: { { Lip } } = {}

			for row = -count, count - 1 do
				local here, above = line[row], line[row + 1]
				if not here or not here.Part or not wallish(here.Normal) then continue end
				if above and above.Depth - here.Depth < Scan.Lip and above.Normal.Y <= Settings.Top then continue end

				local lip = self:_findTop(here.Position, normal)
				if not lip then continue end

				local joined: { Lip }? = nil

				for _, run in open do
					local apart = run[#run].Position - lip.Position

					if not carried[run] and math.abs(apart.Y) <= Scan.Slack and math.abs(apart:Dot(normal)) <= Scan.Break then
						joined = run
						break
					end
				end

				local into = joined or {}

				if not joined then
					table.insert(runs, into)
				end

				table.insert(into, lip)
				carried[into] = true
				table.insert(continued, into)
			end

			open = continued
			self:_breathe()
		end

		local spacing = math.max(1, math.round(Settings.Graph.Spacing / Scan.Pitch))

		for _, run in runs do
			if #run < Scan.Run then
				local middle = math.ceil(#run / 2)

				self:_addNode("Hold", run[middle], facing(run, middle, normal))
				self:_breathe()
				continue
			end

			local inset = if #run >= Scan.Inner then 1 else 0

			for index = 1 + inset, #run - inset, spacing do
				self:_addNode("Ledge", run[index], facing(run, index, normal))
				self:_breathe()
			end
		end

		self.Patches[patch.Key] = os.clock()
	end
end
