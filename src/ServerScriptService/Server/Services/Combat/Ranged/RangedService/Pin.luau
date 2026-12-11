local Jloader = require("@game/ReplicatedStorage/JLoader")

local Pin = {}

local PINNED = "ImpalePinned"
local IGNORED = { { "World", "Live" }, { "World", "Corpses" }, { "World", "Visuals" } }

local function ignored(): { Instance }
	local list: { Instance } = {}

	for _, path in IGNORED do
		local found: Instance? = workspace

		for _, segment in path do
			found = found and found:FindFirstChild(segment)
		end

		if found then
			table.insert(list, found)
		end
	end

	return list
end

local function release(victim: Model)
	local corpse = Jloader.GetService("CorpseService"):Resolve(victim)

	for _, model in { victim, corpse } do
		local torso = model and model:FindFirstChild("Torso")

		if torso and torso:IsA("BasePart") and torso:GetAttribute(PINNED) then
			torso:SetAttribute(PINNED, nil)
			torso.Anchored = false
		end
	end
end

local function alive(victim: Model): boolean
	local humanoid = victim:FindFirstChildOfClass("Humanoid")
	return humanoid ~= nil and humanoid.Health > 0
end

function Pin.Wall(from: Vector3, direction: Vector3, reach: number, steep: number): RaycastResult?
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignored()
	params.RespectCanCollide = true

	local hit = workspace:Raycast(from, direction * reach, params)
	if not hit or math.abs(hit.Normal.Y) > steep then return nil end

	return hit
end

function Pin.Throw(victim: Model, velocity: Vector3)
	for _, part in victim:GetDescendants() do
		if not part:IsA("BasePart") or part.Anchored then continue end

		local ok, can = pcall(part.CanSetNetworkOwnership, part)

		if ok and can then
			part:SetNetworkOwner(nil)
		end

		part.AssemblyLinearVelocity = velocity
	end
end

function Pin.Hold(shot, victim: Model, wall: RaycastResult, direction: Vector3, settings)
	local torso = victim:FindFirstChild("Torso")
	if not victim.Parent or not torso or not torso:IsA("BasePart") then return end

	local out = Vector3.new(wall.Normal.X, 0, wall.Normal.Z)
	out = if out.Magnitude > 1e-3 then out.Unit else -direction

	local at = wall.Position + out * (torso.Size.Z / 2 + settings.Gap)

	torso.CFrame = CFrame.lookAt(at, at + out)
	torso.AssemblyLinearVelocity = Vector3.zero
	torso.Anchored = true
	torso:SetAttribute(PINNED, true)

	local GlobalFunctions = Jloader.GlobalFunctions

	if alive(victim) then
		GlobalFunctions.StatusService:ApplyStatus(victim, GlobalFunctions.RagdollService.Settings.Status, true, settings.Hold)
	end

	local spear = Jloader.GetService("LandingService"):Pin(shot, wall, direction)
	local done = false

	local function finish()
		if done then return end
		done = true

		release(victim)
	end

	if not spear then
		task.delay(settings.Hold, finish)
		return
	end

	spear.AncestryChanged:Connect(function()
		if not spear:IsDescendantOf(workspace) then
			finish()
		end
	end)

	task.delay(settings.Hold, function()
		if alive(victim) then
			finish()
		end
	end)
end

return Pin
