local Types = require("../Types")

type Node = Types.Node

return function(ClimbHandler)
	local Settings = ClimbHandler.Settings
	local Vault = Settings.Vault
	local Auto = Vault.Auto
	local FLAT = Vector3.new(1, 0, 1)
	local UP = Vector3.yAxis

	--@ A wall stands up from the ground, or leans back from it a little. Under a step of a flight of stairs there is another well in front, or the feet are already sunk in it, and a body gets up those by itself
	local function upright(self, toward: Vector3, distance: number, height: number): boolean
		local foot = Auto.Foot
		local rays = self:_rays()
		local position = self.Root.Position
		if workspace:Raycast(position, UP * foot.Height, rays) then return false end

		local under = workspace:Raycast(position + UP * foot.Height, toward * distance, rays)

		return under == nil or under.Normal.Y > Settings.Wall or distance - under.Distance <= foot.Slack + (height - foot.Height) * foot.Lean
	end

	--@ Only over what is no fall on the other side: nobody is carried off a roof for walking into its edge
	local function over(self, toward: Vector3, reach: number, high: number, leaned: boolean?): boolean
		local node: Node?, distance: number, height: number = self:_wall(toward, reach, high)
		if not node or (node.Fall or 0) > Auto.Drop then return false end
		if not leaned and not upright(self, toward, distance, height) then return false end

		self:Start(node, true)

		return true
	end

	--@ On foot, over what the body faces: nobody backs or sidles over a wall in a fight. A run goes over in its stride; slower, the wall has to be leaned on for a moment, so standing by one is still possible
	function ClimbHandler:_ahead(deltaTime: number)
		local now = os.clock()
		local pressed = self.Pressed or 0
		local toward: Vector3? = self:_toward()

		self.Pressed = 0

		if not toward or self.Humanoid.FloorMaterial == Enum.Material.Air or now < (self.NoCatchUntil or 0) then return end
		if self.Character:GetAttribute("IsCrouching") then return end

		local root: BasePart = self.Root
		if root.CFrame.LookVector:Dot(toward) < Auto.Front then return end

		local speed = root.AssemblyLinearVelocity:Dot(toward)
		local running = speed >= Auto.Run
		local reach = if running then Auto.Near + speed * Auto.Ahead else Auto.Touch
		local hit = workspace:Raycast(root.Position + UP * Auto.Height, toward * reach, self:_rays())

		if not hit or math.abs(hit.Normal.Y) > Settings.Wall or not self:_climbable(hit.Instance) then return end
		if -(hit.Normal * FLAT).Unit:Dot(toward) < Auto.Facing then return end

		self.Pressed = if running then 0 else pressed + deltaTime

		local leaned = self.Pressed >= Auto.Press
		if now < (self.LookedAt or 0) or not (running or leaned) or not self:_allowed() then return end

		self.LookedAt = now + Auto.Again
		over(self, toward, reach + 1, Vault.High, leaned)
	end

	--@ In the air a ledge at the chest is gone over at once; to hang from it the body would have to drop first. Space held goes over a higher one too
	function ClimbHandler:_overAir(toward: Vector3, rise: number): boolean
		local now = os.clock()
		if rise < -Auto.Fall or now < (self.LookedAt or 0) or self.Character:GetAttribute("IsCrouching") then return false end

		self.LookedAt = now + Auto.Air

		local speed = math.max(self.Root.AssemblyLinearVelocity:Dot(toward), 0)

		return over(self, toward, Auto.Near + speed * Auto.Ahead, if self:_leaping() then Vault.High else Auto.Chest)
	end

	--@ On a hang. Up held with nothing higher to reach for goes over the top
	function ClimbHandler:_rise(input: Vector2, deltaTime: number): boolean
		if input.Y <= 0 or input.X ~= 0 then
			self.Rising = 0
			return false
		end

		self.Rising += deltaTime

		local settled = (not self.Move or self.Move.Rest ~= nil) and not self:_stepping()

		return settled and self.Rising >= Auto.Hold and self:_over(Auto.Drop)
	end
end
