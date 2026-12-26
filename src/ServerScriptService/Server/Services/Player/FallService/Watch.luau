local RunService = game:GetService("RunService")

local RagdollService = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Combat/RagdollService")
local FallLibrary = require("@game/ReplicatedStorage/Libraries/CharacterLibrary/FallLibrary")

local Config = require("./Config")
local Types = require("./Types")

local Watch = {}

local bodies: { [Instance]: Types.Body } = {}

local SOLES = { Vector3.zero, Vector3.xAxis, -Vector3.xAxis, Vector3.zAxis, -Vector3.zAxis }

--@ The middle of a body can hang over an edge its feet are on. One that is up against the edge with its chest, on the way to catching it, is on nothing
local function floorUnder(character: Instance, root: BasePart): Vector3?
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { character }
	params.RespectCanCollide = true

	local least = if character:GetAttribute(RagdollService.Settings.EnabledAttribute) then 0 else Config.Stood

	for _, offset in SOLES do
		local hit = workspace:Raycast(root.Position + offset, Vector3.yAxis * -Config.Floor, params)
		if hit and hit.Distance >= least then return hit.Position end
	end

	return nil
end

local function track(character: Instance)
	if not character:IsA("Model") then return end

	local root = character:WaitForChild("HumanoidRootPart", Config.Timeout)

	if root and root:IsA("BasePart") and character.Parent then
		bodies[character] = { Root = root, Fall = FallLibrary.New(), Fallen = 0, At = 0 }
	end
end

--@ What stopped a body isn't always under it on that frame: it can glance off an edge and come to rest beside it.
local function settle(character: Instance, body: Types.Body, now: number, landed: Types.Landed)
	local floor = floorUnder(character, body.Root)
	local fallen = body.Fallen

	if floor or now - body.At > Config.Look then
		body.Fallen = 0
	end

	if floor then
		landed(character :: Model, fallen, floor)
	end
end

function Watch.Run(falling: Types.Falling, landed: Types.Landed)
	local live = workspace:WaitForChild("World"):WaitForChild("Live")

	live.ChildAdded:Connect(track)
	live.ChildRemoved:Connect(function(character)
		bodies[character] = nil
	end)

	for _, character in live:GetChildren() do
		task.spawn(track, character)
	end

	RunService.Heartbeat:Connect(function()
		local now = os.clock()

		for character, body in bodies do
			local root = body.Root
			if root.Anchored then continue end

			local down = -root.AssemblyLinearVelocity.Y
			local fallen = FallLibrary.Follow(body.Fall, down, root.Position.Y, now)

			if fallen > FallLibrary.Safe then
				body.Fallen, body.At = fallen, now
			end

			if body.Fallen > 0 then
				settle(character, body, now, landed)
			end

			if down >= FallLibrary.Falling then
				falling(character :: Model, root, down, body.Fall.Top)
			end
		end
	end)
end

return Watch
