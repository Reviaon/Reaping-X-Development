local CollectionService = game:GetService("CollectionService")

return function(ClimbHandler)
	local Surface = ClimbHandler.Settings.Surface

	local judged: { [BasePart]: boolean } = setmetatable({}, { __mode = "k" }) :: any
	local materials: { [string]: boolean } = {}
	local names: { [string]: boolean } = {}

	for _, name in Surface.Never.Materials do
		materials[name] = true
	end

	for _, name in Surface.Never.Names do
		names[name] = true
	end

	local function find(path: { string }): Instance?
		local found: Instance? = workspace

		for _, name in path do
			found = found and found:FindFirstChild(name)
		end

		return found
	end

	local function refused(instance: Instance): boolean
		for _, tag in Surface.Never.Tags do
			if CollectionService:HasTag(instance, tag) then return true end
		end

		return names[instance.Name] == true
	end

	local function judge(part: BasePart): boolean
		local size = part.Size

		if not part.Anchored or not part.CanCollide or part.Transparency >= Surface.Faded then return false end
		if materials[part.Material.Name] or math.max(size.X, size.Y, size.Z) < Surface.Longest then return false end

		local map = find(Surface.Map)
		local at: Instance? = part

		while at and at ~= map do
			if refused(at) then return false end
			at = at.Parent
		end

		return map ~= nil and at == map
	end

	function ClimbHandler:_climbable(instance: Instance): boolean
		if not instance:IsA("BasePart") or instance:IsA("Terrain") or instance:IsA("TrussPart") then return false end

		local known = judged[instance]

		if known == nil then
			known = judge(instance)
			judged[instance] = known
		end

		return known
	end

	function ClimbHandler:_rays(): RaycastParams
		if self.Rays then return self.Rays end

		local through: { Instance } = { self.Character }
		local world = workspace:FindFirstChild(Surface.Map[1])

		for _, name in Surface.Through do
			local folder = world and world:FindFirstChild(name)

			if folder then
				table.insert(through, folder)
			end
		end

		local rays = RaycastParams.new()
		rays.FilterType = Enum.RaycastFilterType.Exclude
		rays.FilterDescendantsInstances = through
		rays.IgnoreWater = true
		rays.RespectCanCollide = true

		local overlap = OverlapParams.new()
		overlap.FilterType = Enum.RaycastFilterType.Exclude
		overlap.FilterDescendantsInstances = through
		overlap.RespectCanCollide = true
		overlap.MaxParts = 1

		self.Rays = rays
		self.Overlap = overlap

		return rays
	end
end
